# iPad1 (S5L8930 / A4) Linux direct-boot blueprint for `blake-lucas/qemu-ios`

**Scope:** research only (no project source modified). Based on the actual current source in a fresh clone.

- Repo inspected: `https://github.com/blake-lucas/qemu-ios` (branch `main`)
- Commit: `caccc2b` ("Merge dev/issues-66-67..." / lighttouch-v0.0.16)
- Cloned to: `/tmp/opencode/research/iceman-qemu-ios/`
- QEMU version: `11.0.5` (`VERSION` file; also `git describe` => `lighttouch-v0.0.16`)
- Build system: Meson under the QEMU `configure` + `make` wrapper (`docs/devel/build-system.rst`)

## Files / symbols inspected (concrete)

- `hw/arm/ipad1.c` (2742 lines) — A4 machine (`iPad 1 (K48AP, S5L8930)`, `-M ipad1`; subclasses `iPod-Touch-4G`, `iPhone-4`).
  - `IPad1MachineState` / `IPad1MachineClass` (typedefs around `hw/arm/ipad1.c:332-419`).
  - Boot properties/state: `kboot_path/iboot_path/bootrom_path` (`ipad1.c:360-365`, getters/setters ~`2009-2067`, finalize frees ~`2531-2543`).
  - Boot constants: `KBOOT_MAGIC "K48KBOOT"`, `KBOOT_TRAILER_LEN 24`, `IPAD1_IBOOT_BASE 0x5ff00000`, `KBOOT_SEGMENT_LEN` (`ipad1.c:419-423`).
  - `ipad1_cpu_reset(void *opaque)` (`ipad1.c:706-?`, registration at `ipad1.c:1960`).
  - `ipad1_machine_reset(MachineState *machine, ResetType type)` (`ipad1.c:690-704`), wired as `mc->reset` (`ipad1.c:2580`).
  - `ipad1_init(MachineState *machine)` (`ipad1.c:1324-1961`), wired as `mc->init` (`ipad1.c:2579`).
  - Machine type: `TYPE_IPAD1_MACHINE` / `ipad1_machine_info` / `ipad1_machine_types()` (`ipad1.c:332-333,2723-2742`); `arm_machine_interfaces` used.
- `include/hw/arm/s5l8930.h` (355 lines shown) — memory map / IRQ / device type names.
- `include/hw/arm/boot.h` — `struct arm_boot_info`, `arm_load_kernel()`, `arm_load_dtb()`.
- `hw/arm/boot.c` — ARM Linux boot implementation (load, DTB, bootloader blob, reset).

## Current boot flow (what exists)

### Memory layout (init, `ipad1_init` ~`1349-1408`)
- DRAM RAM: `s->dram` size `s->board->dram_size` (K48/N81 0x10000000 = 256 MiB; N90 0x20000000) mapped at `S5L8930_DRAM_BASE = 0x40000000` (`s5l8930.h:15-17`, `ipad1.c:1356-1360`).
- DRAM mirror: `s->dram_hi` alias at `S5L8930_DRAM_BASE + dram_size` (`0x50000000` for 256 MiB) (`ipad1.c:1361-1369`).
- SRAM: 0x00040000 at `S5L8930_SRAM_BASE = 0x84000000` (`ipad1.c:1370-1373`, `s5l8930.h:18-19`).
- Boot ROM (only `bootrom=` mode): ROM blob mapped at 0x0 and alias 0xbf000000 (`ipad1.c:1381-1401`).
- Non-bootrom modes: DRAM low page alias `dram_lo` maps DRAM page 0 at PA 0 (`ipad1.c:1402-1415`) for kernel reset-vector page.
- Periph unimplemented window: `0x80000000..0xc0000000` (`ipad1.c:1378`).

### CPU/reset wiring
- CPU created in `ipad1_init`: `object_new(machine->cpu_type)` (default `cortex-a8`), no EL2/EL3, `has_el3/has_el2 false`, realized, custom CP regs (`ipad1.c:1343-1355`). Only one A-profile CPU; `mc->max_cpus=2, default_cpus=2` is for AP + IOP core (IOP is a separate custom device, not a second ARMCPU in `first_cpu` list; `ipad1.c:2581-2587`).
- `qemu_register_reset(ipad1_cpu_reset, s)` at end of `ipad1_init` (`ipad1.c:1960`).
- `mc->reset = ipad1_machine_reset` (`ipad1.c:2580`); `ipad1_machine_reset` calls `qemu_devices_reset(type)` then restores i2c0-2 CTRL/STATUS for resume (`ipad1.c:690-704`). (`qemu_register_reset` handlers run as part of device reset machinery.)

### `ipad1_cpu_reset` (entry selection, `ipad1.c:706-940`)
1. `cpu_reset(cs)`.
2. If `resume_boot` and PMU resume marker (`'XSOM' 'PSUS'` at `DRAM+0x80`) is present: sets `r0=0`, `PC=0`, returns (`ipad1_resume`, `ipad1.c:647-669`).
3. Resets GLES/guest-pkg/agent.
4. If `bootrom_path`: `PC = 0` and return.
5. If `iboot_path`: load file to `IPAD1_IBOOT_BASE (0x5ff00000)`, `PC = IPAD1_IBOOT_BASE`, return.
6. Else `kboot_path`: validate 24-byte trailer (magic `K48KBOOT`, fields `load_pa, entry_pa, bootargs_pa, image_len` LE u32 at trailer+8..+20), bounds-check against DRAM, optionally quiet bootargs, patch DT-in-kboot (baseband/camera/venc/gyro/accel/product/usb), copy image to `load_pa`, apply `K48SEG` segments (zero-fill or copy), then set entry state:
   - `s->cpu->env.regs[0] = bootargs_pa;`
   - `cpu_set_pc(cs, entry_pa);` (`ipad1.c:927-940`)
   - Comment: "cpu_reset leaves us in SVC mode, IRQ/FIQ masked, MMU and caches off."

### Existing boot-mode exclusivity
- `ipad1_init` rejects unless exactly one of iboot/bootrom/kboot is set (`ipad1.c:1337-1340`).
- PMU AP-power / suspend wiring is only enabled for kboot mode (`ipad1.c:1289-1294`).

## QEMU ARM Linux boot APIs available in this tree

`include/hw/arm/boot.h`:
- `void arm_load_kernel(ARMCPU *cpu, MachineState *ms, struct arm_boot_info *info);`
- `int arm_load_dtb(hwaddr addr, const struct arm_boot_info *binfo, hwaddr addr_limit, AddressSpace *as, MachineState *ms, ARMCPU *cpu);` (`boot.h:181-189`)
- `struct arm_boot_info` fields include `ram_size, loader_start, dtb_start/dtb_limit, kernel_filename/cmdline/initrd_filename/dtb_filename (arm_load_kernel copies these from MachineState), board_id, skip_dtb_autoload, get_dtb, modify_dtb, psci_conduit, entry, initrd_start/size, is_linux, ...` (`boot.h:55-170`).

`hw/arm/boot.c` behavior (QEMU 11.0.5):
- `arm_load_kernel()` (`boot.c:1173+`) registers `do_cpu_reset()` for *all* existing CPUs (`qemu_register_reset(do_cpu_reset, ARM_CPU(cs))`), copies kernel/initrd/dtb/cmdline from `MachineState`, loads kernel (ELF/uImage/AArch64 image/raw), places initrd, sets up DTB, writes bootloader blob, and (unless `skip_dtb_autoload`) calls `arm_load_dtb()`.
- 32-bit raw kernel path: entry = `loader_start + KERNEL_LOAD_ADDR` (`KERNEL_LOAD_ADDR = 0x00010000`, `boot.c:42/961-970`), loaded via `load_image_targphys_as()` (not ROM-backed).
- `arm_load_dtb()` (`boot.c:467+`) loads user DTB or `get_dtb()`, nop's existing `/memory` nodes, adds memory node from `binfo->loader_start`/`binfo->ram_size` (or NUMA), ensures `/chosen`, sets `bootargs` from `ms->kernel_cmdline`, sets `linux,initrd-start/end` when initrd present, adds PSCI node when configured, calls `modify_dtb`, then installs DTB as a ROM blob (`rom_add_blob_fixed_as`) and registers seed randomization.
- `do_cpu_reset()` for Linux (`boot.c:660+`): `cpu_reset(cs)`; for AArch32 non-EL2/EL3 target EL1 calls `arm_emulate_firmware_reset(cs, target_el)`; primary CPU sets `PC = info->loader_start` (bootloader blob). Bootloader blob (32-bit) sets `r0=0, r1=board_id, r2=fixupcontext[FIXUP_ARGPTR]` (DTB or ATAGS) and jumps to `entry` (`boot.c` fixup/bootloader setup around `1000-1115`).

## Recommended integration (fits existing machine/reset model)

**Recommendation:** implement Linux direct boot in `ipad1_cpu_reset()` (same pattern as kboot/iboot) rather than calling `arm_load_kernel()`.

Why this is the safest fit here:
- `arm_load_kernel()` registers its own `do_cpu_reset` for all CPUs (`boot.c:1187-1190`) while this machine already registers `ipad1_cpu_reset` (`ipad1.c:1960`) and owns reset in machine-specific ways (resume, PMU/I2C, gles/pkg/agent reset). Registering both would double-reset/conflict.
- `arm_load_kernel()`'s 32-bit raw-kernel path loads kernel/initrd with `load_image_targphys_as()` (RAM writes), not ROM blobs; only the bootloader/DTB are ROM-backed (`boot.c:962-1025,1094,639`). On reset, zeroed RAM would lose kernel/initrd unless reloaded.
- The machine already has a file-reload-on-reset model (`ipad1_cpu_reset` reads kboot/iboot each reset), which is reset-safe and simple.
- We need explicit control of r0/r1/r2/PC and load addresses for bring-up.

(Alternative: use `arm_load_kernel()` only when linux_boot is selected, do not register `ipad1_cpu_reset`, and make kernel/initrd ROM-backed by a custom loader; workable but a larger behavioral change.)

## Exact implementation blueprint

### 1) State / properties (`ipad1.c`)

Add to `IPad1MachineState` (near other boot-path fields around `ipad1.c:360-420`):
```c
char *dtb_path;            /* -dtb (Linux DTB) */
char *initrd_path;         /* -initrd */
char *kernel_cmdline;      /* -append */
bool linux_boot;           /* derived: machine->kernel_filename != NULL */
hwaddr kernel_entry;       /* cached for reset */
hwaddr dtb_addr;           /* cached for reset */
hwaddr initrd_start;
hwaddr initrd_size;
```

Notes:
- QEMU already parses `-kernel/-dtb/-initrd/-append` into `MachineState` (`machine->kernel_filename`, `machine->dtb`, `machine->initrd_filename`, `machine->kernel_cmdline`). No custom QOM properties are required.
- Optional convenience: expose aliases `dtb/initrd/append` as machine properties mirroring MachineState, but not necessary.

Add property accessors/finalize only for any new custom fields you add (not needed if you only use MachineState fields). If you add `dtb_path` etc., also free them in `ipad1_instance_finalize` and add `object_class_property_add_str` in `ipad1_class_init`.

### 2) Boot-mode selection (`ipad1_init`, `ipad1.c:1337-1340`)

Replace the exclusivity check with:
```c
bool linux_boot = machine->kernel_filename != NULL;
int boot_modes = !!s->kboot_path + !!s->iboot_path + !!s->bootrom_path + linux_boot;
if (boot_modes != 1) {
    error_report("ipad1: specify exactly one of -kernel, iboot=, bootrom=, or kboot=");
    exit(1);
}
s->linux_boot = linux_boot;
```

Also gate iBoot-specific suspend/PMU behavior as today (`s->kboot_path && !bootrom && !iboot`) or decide explicitly whether Linux boot should use PMGR hibernate path (default: no, keep it iOS-kboot-specific).

### 3) Reset wiring

Keep `ipad1_machine_reset` unchanged (it already resets devices and fixes I2C on resume; `ipad1.c:690-704`). Keep `qemu_register_reset(ipad1_cpu_reset, s)` (`ipad1.c:1960`).

Add a Linux branch at the top of `ipad1_cpu_reset` after `cpu_reset(cs)` and before the kboot/iboot/bootrom logic:
```c
if (s->linux_boot) {
    ipad1_linux_reset(s, cs);
    return;
}
```

(Do this after `cpu_reset(cs)`; do not do the iOS resume marker path for linux_boot unless intentionally supported.)

### 4) Linux load/reset helper (new static function in `ipad1.c`)

Add includes:
```c
#include "hw/arm/boot.h"
#include "hw/core/loader.h"
#include "system/device_tree.h"   /* qemu_fdt_* / load_device_tree helpers */
#include "qemu/cutils.h"          /* load_image_targphys_as etc. may already be visible */
```
(Only include what is actually needed; this tree already includes some loader headers indirectly.)

Proposed function signature:
```c
static void ipad1_linux_reset(IPad1MachineState *s, CPUState *cs)
```

Implementation steps (concrete):

1. **Compute load layout** (constants / locals):
   - `hwaddr ram_base = S5L8930_DRAM_BASE;` (0x40000000)
   - `hwaddr ram_size = s->board->dram_size;`
   - `hwaddr kernel_load = ram_base + 0x00010000;` (QEMU ARM 32-bit `KERNEL_LOAD_ADDR` equivalent; keep local constant)
   - `hwaddr ram_end = ram_base + ram_size;`
   - `AddressSpace *as = arm_boot_address_space ?` not needed; use `get_system_memory()`/`address_space_memory` or `arm_boot_address_space(s->cpu, &info)`.

2. **Load kernel (raw/zImage)**
   - Minimal: `int kernel_size = load_image_targphys(machine->kernel_filename, kernel_load, ram_end - kernel_load);` (or `_as` variant). Error if `< 0`.
   - For zImage this is fine (zImage is self-decompressing; entry is start of zImage).
   - Optional extension: try `load_uimage_as(...)` then ELF (`arm_load_elf` is static in boot.c, so not callable) then raw; for this board raw zImage is the expected input.
   - Entry: `hwaddr entry = kernel_load;`

3. **Load initrd (optional)**
   - If `machine->initrd_filename`:
     - place initrd after kernel, page-aligned: `hwaddr initrd_start = QEMU_ALIGN_UP(kernel_load + kernel_size, 4 * KiB);`
     - better follow QEMU convention to avoid decompress overlap: `initrd_start = MAX(initrd_start, ram_base + MIN(ram_size / 2, 128 * MiB));` (same heuristic as `boot.c:997-1013`).
     - `int initrd_size = load_ramdisk(machine->initrd_filename, initrd_start, ram_end - initrd_start);` fallback to `load_image_targphys()` if needed.
     - store `s->initrd_start/size`.

4. **Load DTB (recommended required for Linux on this board)**
   - Require `machine->dtb` for now (fail with clear error) because this machine has no ATAGS/generator and Linux bring-up should use DTB.
   - `void *fdt = load_device_tree(machine->dtb, &dtb_size);` (from `device_tree.h`).
   - Patch DTB:
     - ensure `/chosen` exists (`qemu_fdt_add_path`/`qemu_fdt_getprop` pattern; see `boot.c: fdt_path_offset`).
     - set bootargs: if `machine->kernel_cmdline && *machine->kernel_cmdline`, `qemu_fdt_setprop_string(fdt, "/chosen", "bootargs", machine->kernel_cmdline);`
     - set initrd props when initrd present: `/chosen.linux,initrd-start` and `/chosen.linux,initrd-end` as sized cells (#address-cells/#size-cells from DT).
     - ensure memory node matches emulated RAM (`/memory@40000000`, reg = <0x40000000 size> or 64-bit form depending on cells). Simplest: use `arm_load_dtb()`-style logic or call `arm_load_dtb()` once in init-not-done path. (See pitfall below.)
   - Place DTB above initrd, 4K-aligned: `dtb_addr = QEMU_ALIGN_UP(initrd_start + initrd_size, 4 * KiB);` (or 2MiB if you want to mirror arm64 rule; 4K is enough for 32-bit). Ensure within RAM.
   - Write DTB to RAM: `rom_add_blob_fixed_as("dtb", fdt, dtb_size, dtb_addr, &address_space_memory);` (preferred; reset-safe) or `address_space_write(...)` if reloading each reset. Don't `g_free(fdt)` if owned by ROM blob; follow `arm_load_dtb` pattern.

5. **Set CPU entry registers (Linux ARM 32-bit DTB boot protocol)**
   - CPU is already `cpu_reset(cs)` done (SVC, MMU/caches off, IRQ/FIQ masked) — matches kernel entry expectations.
   - `s->cpu->env.regs[0] = 0;          /* r0 = 0 */`
   - `s->cpu->env.regs[1] = 0;          /* r1 = 0 (machine type; 0 safe for DTB boot) */`
   - `s->cpu->env.regs[2] = dtb_addr;   /* r2 = physical DTB pointer */`
   - `cpu_set_pc(cs, entry);            /* PC = zImage/raw kernel entry */`
   - Do not enable MMU/caches; do not set SCTLR except what cpu_reset gives.

6. **Reset/reload semantics**
   - Because this runs in `ipad1_cpu_reset` (qemu_register_reset handler), it is invoked on system reset.
   - Reload kernel/initrd from files on every reset (same as kboot/iboot). This avoids stale RAM after reset.
   - DTB: either rebuild/rewrite each reset, or install once as ROM blob in init (ROM blobs are restored automatically; `arm_load_dtb` uses `rom_add_blob_fixed_as` + `qemu_register_reset_nosnapshotload(qemu_fdt_randomize_seeds, ...)`). Do not call `arm_load_dtb()` repeatedly in a way that leaks/re-registers blobs.

### 5) Where to hook for "ROM-blob once" alternative (cleaner I/O)

If preferred, load files in `ipad1_init()` when `linux_boot` is true (after RAM is created) and install as ROM blobs:
- kernel: read file and `rom_add_blob_fixed_as("linux-kernel", data, size, kernel_load, as)`.
- initrd: `rom_add_blob_fixed_as("linux-initrd", ...)`.
- dtb: use `load_device_tree` + patch + `rom_add_blob_fixed_as` (or call `arm_load_dtb()` once with a prepared `struct arm_boot_info`).
- then in reset only set registers/PC.

This is reset-safe and avoids per-reset disk I/O, but needs care not to conflict with qemu_devices_reset ordering. Either way is acceptable; the reset-reload path is closest to existing code.

### 6) Minimal `arm_load_dtb()` reuse (recommended for DTB patching)

To avoid hand-rolling FDT memory/bootargs/initrd patching, you can reuse `arm_load_dtb()`:

```c
struct arm_boot_info info = {0};
info.loader_start = ram_base;
info.ram_size = ram_size;
info.dtb_filename = machine->dtb;
info.kernel_cmdline = machine->kernel_cmdline; /* arm_load_dtb reads ms->kernel_cmdline; set both */
info.initrd_start = initrd_start;
info.initrd_size = initrd_size;
info.board_id = 0;
```

Call once during init (or in a machine-done notifier) after addresses are known:
`arm_load_dtb(dtb_addr, &info, ram_end, &address_space_memory, MACHINE(s), s->cpu);`

Caveats:
- `arm_load_dtb()` installs ROM blob and updates `ms->fdt`; call once.
- It expects `/ #address-cells/#size-cells` and may rewrite `/memory` nodes (desirable).
- It reads bootargs from `ms->kernel_cmdline` (function uses `ms->kernel_cmdline`), not only `binfo->kernel_cmdline`.

### 7) Proposed minimal unified diff (not applied)

```diff
diff --git a/hw/arm/ipad1.c b/hw/arm/ipad1.c
--- a/hw/arm/ipad1.c
+++ b/hw/arm/ipad1.c
@@
 #include "qemu/osdep.h"
 #include "hw/arm/ios-boot-args.h"
 #include "hw/arm/machines-qom.h"
+#include "hw/arm/boot.h"
+#include "hw/core/loader.h"
+#include "system/device_tree.h"
@@
 struct IPad1MachineState {
@@
     char *kboot_path;
@@
     char *bootrom_path;
+    bool linux_boot;
+    hwaddr linux_entry;
+    hwaddr linux_dtb_addr;
@@
 };
@@
+#define A4_LINUX_KERNEL_LOAD_ADDR 0x00010000 /* QEMU ARM32 KERNEL_LOAD_ADDR */
+
+static void ipad1_linux_reset(IPad1MachineState *s, CPUState *cs)
+{
+    MachineState *machine = MACHINE(s);
+    hwaddr ram_base = S5L8930_DRAM_BASE;
+    hwaddr ram_size = s->board->dram_size;
+    hwaddr kernel_load = ram_base + A4_LINUX_KERNEL_LOAD_ADDR;
+    hwaddr ram_end = ram_base + ram_size;
+    int kernel_size;
+    hwaddr initrd_start = 0;
+    int initrd_size = 0;
+
+    kernel_size = load_image_targphys(machine->kernel_filename, kernel_load,
+                                      ram_end - kernel_load);
+    if (kernel_size < 0) {
+        error_report("ipad1: could not load kernel '%s'", machine->kernel_filename);
+        exit(1);
+    }
+
+    initrd_start = QEMU_ALIGN_UP(kernel_load + kernel_size, 4 * KiB);
+    initrd_start = MAX(initrd_start, ram_base + MIN(ram_size / 2, 128 * MiB));
+    if (machine->initrd_filename) {
+        initrd_size = load_ramdisk(machine->initrd_filename, initrd_start,
+                                   ram_end - initrd_start);
+        if (initrd_size < 0) {
+            initrd_size = load_image_targphys(machine->initrd_filename,
+                                              initrd_start,
+                                              ram_end - initrd_start);
+        }
+        if (initrd_size < 0) {
+            error_report("ipad1: could not load initrd '%s'", machine->initrd_filename);
+            exit(1);
+        }
+    }
+
+    if (!machine->dtb) {
+        error_report("ipad1: -dtb is required for -kernel Linux boot on this machine");
+        exit(1);
+    }
+    /* TODO: load/patch DTB (bootargs, initrd, memory) and place in RAM.
+     * Prefer arm_load_dtb() once-init ROM blob + cached dtb_addr; or rebuild here. */
+    if (!s->linux_dtb_addr) {
+        error_report("ipad1: linux DTB not initialized");
+        exit(1);
+    }
+
+    s->cpu->env.regs[0] = 0;
+    s->cpu->env.regs[1] = 0; /* DTB boot: machine number unused */
+    s->cpu->env.regs[2] = s->linux_dtb_addr;
+    cpu_set_pc(cs, kernel_load);
+}
+
 static void ipad1_cpu_reset(void *opaque)
 {
     IPad1MachineState *s = IPAD1_MACHINE(opaque);
     CPUState *cs = CPU(s->cpu);
@@
     cpu_reset(cs);
+    if (s->linux_boot) {
+        ipad1_linux_reset(s, cs);
+        return;
+    }
     /* Across a hibernate DRAM is kept, and with it the guest's side of these. */
     if (resume_boot && s->pmu && ipad1_resume(s)) {
         return;
     }
@@
 static void ipad1_init(MachineState *machine)
 {
     IPad1MachineState *s = IPAD1_MACHINE(machine);
@@
-    if (!!s->kboot_path + !!s->iboot_path + !!s->bootrom_path != 1) {
-        error_report("ipad1: specify exactly one of iboot=, bootrom=, or kboot=");
+    s->linux_boot = machine->kernel_filename != NULL;
+    if (!!s->kboot_path + !!s->iboot_path + !!s->bootrom_path + s->linux_boot != 1) {
+        error_report("ipad1: specify exactly one of -kernel, iboot=, bootrom=, or kboot=");
         exit(1);
     }
@@
-    /* ... existing PMU AP power wiring for kboot only ... */
+    /* kboot-only PMU hibernate wiring remains unchanged */
```

The TODO in the diff is intentional: DTB load/patch must be completed (see section 6). A complete patch should either (a) build a `struct arm_boot_info` and call `arm_load_dtb()` once (init or first reset, storing `dtb_addr`), or (b) manually load DTB and set `/chosen/bootargs`, `linux,initrd-start/end`, and memory nodes with `qemu_fdt_*`.

### 8) DTB bootargs/initrd/memory patching (libfdt / qemu_fdt)

If not using `arm_load_dtb()` directly, use the QEMU fdt helpers (backed by libfdt in this tree):
- `load_device_tree(filename, &size)` (`device_tree.c`)
- `qemu_fdt_add_subnode`, `qemu_fdt_setprop_string`, `qemu_fdt_setprop_sized_cells`, `qemu_fdt_getprop_cell`
- set `/chosen/bootargs` to `machine->kernel_cmdline`
- set `/chosen/linux,initrd-start` and `/chosen/linux,initrd-end` (sized by `#address-cells` from root)
- ensure memory node covers `0x40000000..+ram_size` (and do not leave conflicting stale /memory nodes)

Using `arm_load_dtb()` is preferred because it already does this correctly and also handles memory-node cleanup/NUMA/PSCI (`boot.c:467-660`).

### 9) Register/entry contract at CPU handoff

For 32-bit ARM Linux zImage with DTB (the target case):
- `r0 = 0`
- `r1 = 0` (machine number; must be 0/~0-safe for DTB boot; DTB pointer is authoritative)
- `r2 = dtb_addr` (physical address of DTB blob in RAM)
- `PC = kernel entry` (`ram_base + 0x10000` for raw/zImage in this layout)
- `CPSR`: SVC, IRQ/FIQ masked, ARM state (A32) — satisfied by `cpu_reset()` path used by existing code
- MMU off, data cache off, instruction cache may be on/off (kernel handles); `cpu_reset()` leaves MMU/caches off (existing comment at `ipad1.c:937`).

If using QEMU's standard bootloader (`arm_load_kernel` path) instead, QEMU places a small stub at `loader_start` that sets r0/r1/r2 from fixups and jumps to `entry`; `do_cpu_reset` sets PC to `loader_start` (`boot.c:660-760,1000-1115`).

## Pitfalls / constraints

1. **Do not double-register reset handlers.** `ipad1_cpu_reset` is already registered (`ipad1.c:1960`). `arm_load_kernel()` would also register `do_cpu_reset()` for every CPU (`boot.c:1187-1190`).
2. **32-bit raw kernel reset-safety.** `arm_load_kernel()` loads raw 32-bit kernels/initrd via `load_image_targphys_as()` (RAM writes, not ROM blobs). ROM-backed in this path are bootloader and DTB only. With our custom RAM setup, a reset can wipe RAM contents. Prefer reload-on-reset (existing kboot model) or install kernel/initrd as ROM blobs.
3. **DRAM base is non-zero (0x40000000).** `loader_start`/memory base must be `S5L8930_DRAM_BASE`, not 0. Kernel load address should be `0x40010000` (base+0x10000).
4. **DTB memory nodes.** `arm_load_dtb()` nops `/memory*` and recreates memory from `loader_start/ram_size`; this is good. Hand-rolled DTB patching must do equivalent.
5. **kboot DT patching is iOS-specific.** The existing kboot path edits the iBoot-style DT embedded in the kboot bundle (`a4_dt_edit/unmatch`, `ipad1.c:777-869`). Linux DTB is a real FDT; do not run kboot DT mutations on it.
6. **Resume/hibernate path.** `ipad1_resume()` / PMU AP-power wiring assumes iOS kboot image and iOS suspend markers. Keep Linux boot separate.
7. **BootROM low-page alias.** Non-bootrom modes map `dram_lo` at PA 0 (`ipad1.c:1402-1415`). Linux boot should keep this harmless; ensure no conflict with chosen load addresses (we load at 0x40010000, not 0).
8. **SMP.** Only one A-profile CPU is realized; IOP core is custom. `arm_load_kernel()` would see 1 CPU; manual path should set regs only for primary CPU.
9. **Image format.** `load_image_targphys()` handles raw images/zImage blobs as bytes; uImage/ELF would need extra handling if required (arm_load_kernel handles them, but has the integration caveats above).
10. **-dtb required.** For this machine there is no ATAGS board setup; require DTB for `-kernel` mode with a clear error.

## Build commands (qemu-system-arm only)

From repo root (`/tmp/opencode/research/iceman-qemu-ios/`, QEMU 11.0.5, Meson build system):

```sh
mkdir -p build
cd build
../configure --target-list=arm-softmmu --disable-werror
make -j"$(nproc)" qemu-system-arm
# binary: ./build/qemu-system-arm
```

Notes:
- This fork is commonly configured with more options in practice (e.g. SDL/GTK depending on host), but the minimal target build is `--target-list=arm-softmmu`.
- If reconfiguring an existing build dir, use `rm -rf build` or `meson setup --reconfigure ...` as appropriate; QEMU's configure wrapper handles meson.

## Suggested smoke test (once implemented)

```sh
./build/qemu-system-arm -M ipad1 \
  -kernel /path/to/zImage \
  -dtb /path/to/s5l8930-ipad1.dtb \
  -initrd /path/to/initramfs.cpio.gz \
  -append "console=ttySAC0,115200 earlycon keep_bootcon rdinit=/bin/sh" \
  -nographic -monitor none
```

(Adjust console/append/DTB name to the actual Linux port; this command only shows wiring of the requested QEMU options.)
