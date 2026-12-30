# qemu-ios (blake-lucas/qemu-ios) reuse plan for Linux boot on Apple A4 / S5L8930 (iPhone 4 n90ap)

## Scope / constraints
- Read-only investigation (GitHub API + raw.githubusercontent.com). No local source modifications, no builds, no downloads beyond small API/raw fetches.
- Target guest: `archeYR/linux` branch `apple-n90` (armv7, zImage + DTB), machine `samsung,s5l8930` / `apple,n90` (iPhone 4 GSM / n90ap), console on UART0.
- Host emulator base: `blake-lucas/qemu-ios` (default branch `main`, "QEMU for legacy Apple devices... iPhone 4...").

## 1) qemu-ios: relevant structure

Key files (all on `main`):
- `hw/arm/ipad1.c` - A4/S5L8930 machine implementation (iPad 1 `-M ipad1`, iPod Touch 4G `-M iPod-Touch-4G`, iPhone 4 `-M iPhone-4`). Board variants are data structs (`A4Board`: `a4_k48`, `a4_n81`, `a4_n90`).
- `include/hw/arm/s5l8930.h` - memory map, IRQs, device type names, helpers.
- `hw/arm/s5l8930_pmgr.c` - PMGR (PLLs/clock gates/watchdog) + 24MHz timebase + event timers at PMGR+0x2000.
- `hw/arm/s5l8930_gpio.c` - GPIO.
- `hw/arm/s5l8930_i2c.c` (+ PMU etc. in same area), `s5l8930_cdma.c`, `s5l8930_h2fmi.c`, `s5l8930_dart.c`, `s5l8930_sha1.c`, `s5l8930_i2s.c`, `s5l8930_isp.c`, `s5l8930_sdio.c`, `s5l8930_ltc4099.c`, `s5l8930_hdq.c`, `s5l8930_bbspi.c`.
- `hw/arm/s5l8920*.c` - reused blocks (PWM, VXD, JPEG, DART/power-related pieces) also linked for CONFIG_IPAD1.
- `hw/arm/meson.build`: `CONFIG_IPAD1` builds `ipad1.c` + s5l8930 devices + s5l8920 selected devices; `hw/char/exynos4210_uart.c` is built via `CONFIG_EXYNOS4`.
- `hw/arm/Kconfig`: `config IPAD1` selects `PL192`, `EXYNOS4`, `IPOD_TOUCH_USB`, `SPLIT_IRQ`, etc.
- `docs/n90/README.md` confirms: "third board on the A4 machine (`hw/arm/ipad1.c`, `a4_n90`). ... boots ... through the real iBoot chain ... kboot only..." and machine is `-M iPhone-4`.

## 2) Machine / boot facts (ipad1.c)

### Machine names / classes
- Base/type: `TYPE_IPAD1_MACHINE` = `"ipad1-machine"`, `-M ipad1` (K48, iPad 1). (`ipad1_machine_types` registers `ipad1` and also `iPod-Touch-4G`, `iPhone-4` as subclasses with different `A4Board` class_data).
- iPhone 4: `MACHINE_TYPE_NAME("iPhone-4")`, parent `ipad1-machine`, board `a4_n90` (`desc = "iPhone 4 (N90AP, S5L8930)"`).

### n90 (a4_n90) board data (important for Linux)
- DRAM: `dram_size = 0x20000000` (512 MiB) at `S5L8930_DRAM_BASE = 0x40000000`.
- CPU: Cortex-A8 (`cpu` object created from `machine->cpu_type`; has_el2/el3 false). Single core.
- Chip/board/fuses: `chipid = {0x31800387, 0x80758000}`, `board_id = 0x00`, n90 product-id bytes present.
- Panel: 640x960, DSI lanes 4; framebuffer default `fb-base = 0x4f700000` (physical in DRAM window).
- UARTs: board uses BT on uart3 (`bt_uart = 3`), gauge on uart5.
- PMGR board PLL defaults: `apll/mpll` set for n90 (K48 defaults otherwise).

### Current boot paths (no Linux -kernel path)
`ipad1_init()` enforces: `specify exactly one of iboot=, bootrom=, or kboot=`. No `arm_load_kernel()` / no `machine->kernel_filename` handling.

Boot mechanisms:
- `bootrom=`: loads 64KB ROM at 0 and alias at 0xBF000000, sets PC=0.
- `iboot=`: loads raw decrypted iBoot image to `0x5ff00000` (`IPAD1_IBOOT_BASE`) and jumps there (r0-r3=0, MMU off).
- `kboot=` (K48KBOOT bundle): on every reset `ipad1_cpu_reset()` reads file, validates magic `"K48KBOOT"` trailer (24 bytes: magic, load_pa, entry_pa, bootargs_pa, image_len), optionally quiets boot args, patches DT in-bundle (`a4_dt_unmatch` for baseband/camera/venc, sets gyro/accel calibration, usb criteria tweaks, product-id), copies image into DRAM at `load_pa`, applies optional `K48SEG` segments, sets `r0 = bootargs_pa`, `PC = entry_pa` (ARM state, SVC, MMU/caches off). Also supports hibernate resume path (`ipad1_resume`) when PMU suspend marker is present.

Reset wiring: `qemu_register_reset(ipad1_cpu_reset, s)` + machine reset does `qemu_devices_reset()` and i2c resume fix on hibernate wake.

### MMIO / devices instantiated (relevant to Linux bring-up)
From `ipad1_init()` / header:
- DRAM RAM at `0x40000000` (board size) + mirror alias `dram_hi` at `0x50000000` (same size) ("iBoot sees DRAM through a second window 256 MiB up"). Also a special low alias `dram_lo` maps DRAM page 0 at PA 0 after bootrom (for iOS kernel reset-vector copy; only for !bootrom).
- SRAM 0x40000 at `0x84000000`.
- Unimplemented peripheral window: `create_unimplemented_device("s5l8930.periph", 0x80000000, 0x40000000)` (logs on -d unimp), then real devices mapped on top.
- ChipID ROM at `0xBF500000` (0x1000).
- CPU debug RAM stub at `0xBF701000`.
- VICs: 4x PL192 (`pl192_manual_init`) at `0xBF200000 + n*0x10000` (n=0..3), daisy-chained VIC3->VIC2->VIC1->VIC0->CPU IRQ/FIQ. This matches Linux DTS.
- PMGR: `TYPE_S5L8930_PMGR` at `0xBF100000` size 0x8000. IRQ0 = timer0 (IRQ 0x06), IRQ1 = timer1 (IRQ 0x05). PMGR contains 24MHz timebase at +0x2000/+0x2004, event timers at +0x2008/+0x2010/+0x2014, watchdog at +0x2020..0x202C.
- GPIO: `s5l8930.gpio` at `0xBFA00000`, IRQ 0x74.
- I2C: `s5l8930.i2c` at `0x83200000 + n*0x100000` (n=0,2 created); IRQ 0x13+n. Many board-specific I2C slaves attached (PMU D1815, codec, sensors etc.).
- UARTs: `exynos4210_uart_create(...)` for UART0..5 at `S5L8930_UART_BASE(n)=0x82500000 + n*0x100000`, IRQ `S5L8930_IRQ_UART(n)=0x16+n` (so UART0 = 0x82500000, IRQ 0x16). Plain UARTs use `serial_hd(i)`; gauge uart uses HDQ chardev; bt uart uses NULL chardev. `serial_hd(0)` is wired (so `-serial ...` targets UART0).
- Display pipeline / DART / SPI / USB OTG+PHY+EHCI+OHCI / SDIO+IOP / SHA1 / PKE / PWM / CDMA+AES / H2FMI / I2S / AMC / scaler / VXD / JPEG / ISP (ISP only if `camera=on`) etc. are instantiated.
- No GIC, no PSCI, no ARM generic timer. Cortex-A8 TCG.

### What `-kernel/-dtb/-initrd/-append` would do today
Nothing: machine ignores `MachineState::kernel_filename/initrd_filename/dtb/kernel_cmdline` and exits unless one of kboot/iboot/bootrom is given.

## 3) Linux (archeYR/linux, branch apple-n90): what it expects

Files inspected:
- `arch/arm/boot/dts/samsung/s5l8930.dtsi`
- `arch/arm/boot/dts/samsung/s5l8930-apple-n90.dts`
- `arch/arm/mach-s5l8930/mach-s5l8930.c`
- `arch/arm/mach-s5l8930/Kconfig`
- `arch/arm/configs/s5l8930_defconfig`
- `drivers/clocksource/s5l8930.c`

### DTS / hardware contract
`s5l8930.dtsi`:
- CPU: `arm,cortex-a8`.
- `soc` simple-bus, ranges 1:1.
- UART0: `compatible = "apple,s5l-uart"`, reg `0x82500000 0x1000`, reg-io-width 4, interrupt-parent vic0, interrupts `<0x16>`, clocks osc24M.
- VIC0-3: `arm,pl192-vic`, regs `0xBF200000/1000`, `0xBF210000`, `0xBF220000`, `0xBF230000`, #interrupt-cells=1.
- Timer0: `compatible = "apple,s5l8930-timer"`, reg `0xBF102000 0x4000`, clocks osc24M, interrupt-parent vic0, interrupts `<0x6>`.
- Fixed clock `osc24M` 24MHz.
- Also declares usbphy/usbotg_hs (DWC2) - not needed for UART shell.

`s5l8930-apple-n90.dts`:
- compatible `"apple,n90", "samsung,s5l8930"`.
- `memory@0 { reg = <0 0x20000000>; }` (512MB)  **but base is 0x0**.
- chosen simple-framebuffer at `0x0f700000` (640x960x4, x8r8g8b8), reserved-memory fbmem/ramoops in same 0-based space.
- No bootargs node.

### Address-map mismatch (critical)
qemu-ios places DRAM at physical `0x40000000` (and mirror at 0x50000000), and default scanout fb at `0x4f700000`. Linux DTS assumes RAM at physical `0x00000000` and fb at `0x00f700000`. Same offsets, different base. For qemu-ios Linux boot, DTB must be adjusted:
- memory: `<0x40000000 0x20000000>`
- framebuffer/fbmem: `0x4f700000` (0x40000000 + 0x0f700000)
- ramoops: `0x4ffe0000` (or keep offset logic; currently 0x0ffe0000 in 0-based map)

Without this, Linux will place/init memmap wrongly (and simplefb will point at wrong RAM).

### Timer driver contract (matches qemu-ios PMGR exactly)
`drivers/clocksource/s5l8930.c` (`TIMER_OF_DECLARE(s5l,"apple,s5l8930-timer",...)`):
- Uses MMIO base from DT (`0xBF102000`).
- Clocksource reads ticks_lo at `base+0x0`, ticks_hi at `base+0x4` (64-bit, rollover-safe). Matches PMGR `TICKS_LO/HI` at 0xBF100000+0x2000/+0x2004.
- Event timer uses `TIMER0_VAL = +0x8` (`0xBF102008`) and `TIMER0_CTRL = +0x10` (`0xBF102010`). Control bits: RUN=1, UPDATE=2. This matches qemu-ios PMGR `PMGR_EVT_COUNT(0)`/`PMGR_EVT_STATE(0)` semantics (`EVT_STATE_START` bit0, `EVT_STATE_UPDATE` bit1).
- IRQ from DT (`0x6` on vic0) matches `S5L8930_IRQ_TIMER0 = 0x06`.
- Reboot writes watchdog-like regs at base+0x20/0x24/0x2c (maps to PMGR WDOG_TMR/RST/CTL area at 0xBF102020..2C) - qemu-ios PMGR models watchdog/reset.

### UART/console contract
- DTS uses `apple,s5l-uart`; `drivers/tty/serial/samsung_tty.c` contains `OF_EARLYCON_DECLARE(s5l, "apple,s5l-uart", apple_s5l_early_console_setup)` and compatible match for `apple,s5l-uart` (s5l-uart name).
- qemu-ios wires real Samsung/Exynos UART model (`exynos4210_uart_create`) at the expected MMIO/IRQ, backed by `serial_hd()` - this is the same UART family already used for iOS in this codebase.
- defconfig: `CONFIG_SERIAL_SAMSUNG=y`, `CONFIG_SERIAL_SAMSUNG_CONSOLE=y`, `CONFIG_SERIAL_EARLYCON=y`.

### Boot/config expectations
From `s5l8930_defconfig`:
- `CONFIG_ARCH_S5L8930=y`, `CONFIG_ARM_VIC=y` (implied/selected by mach), `CONFIG_PLAT_SAMSUNG=y`, `CONFIG_CLKSRC_APPLE_S5L8930`.
- `CONFIG_ARM_APPENDED_DTB=y`, `CONFIG_ATAGS=y`, `CONFIG_ARM_ATAG_DTB_COMPAT_CMDLINE_EXTEND=y`.
- `CONFIG_CMDLINE="console=tty0"`, `CONFIG_CMDLINE_EXTEND=y` (extends bootloader cmdline; does *not* force-drop it except by policy) - for headless UART shell should override with `console=ttySAC0,115200 earlycon=apple_s5l,0x82500000`.
- `CONFIG_AUTO_ZRELADDR=y`, `CONFIG_AEABI=y`.
- `CONFIG_BLK_DEV_INITRD=y`, `CONFIG_RD_GZIP=y`, `CONFIG_DEVTMPFS=y`, `CONFIG_DEVTMPFS_MOUNT=y`, `CONFIG_TMPFS=y`, `CONFIG_PROC_FS=y`, `CONFIG_SYSFS=y`, ext2/ext4 etc.
- No obvious built-in NAND/SD storage driver for Apple S5L8930 H2FMI/IOP path; USB gadget/peripheral exists in DT but not a rootfs path.

### Mach/platform
`arch/arm/mach-s5l8930/mach-s5l8930.c`: DT machine `DT_MACHINE_START(S5L8930, "Samsung S5L8930")`, `.dt_compat = {"samsung,s5l8930", NULL}`, restart via `s5l8930_timer_reboot()`. No custom .map_io/.init_irq needed beyond DT/VIC/timer.

## 4) Concrete delta to boot Linux to UART shell

### Minimal viable path (recommended)
Goal command shape (after changes):
```sh
qemu-system-arm -M iPhone-4 \
  -kernel zImage \
  -dtb s5l8930-apple-n90.qemu.dtb \
  -initrd initramfs.cpio.gz \
  -append "console=ttySAC0,115200 earlycon=apple_s5l,0x82500000 rdinit=/bin/sh panic=-1 loglevel=8" \
  -nographic -serial mon:stdio
```

### A. QEMU code changes (blake-lucas/qemu-ios)

1. **`hw/arm/ipad1.c` - allow Linux kernel boot input**
   - In `ipad1_init()`: relax the exclusivity check to allow `machine->kernel_filename` as a boot source (e.g. exactly one of iboot/bootrom/kboot/kernel). Keep existing behavior for kboot/iboot.
   - Add properties or use `MachineState` fields (`kernel_filename`, `kernel_cmdline`, `initrd_filename`, `dtb`) as QEMU standard.
   - Set `machine->fdt_add_pubkey = false` not needed; but may want to expose `-dtb/-append/-initrd` naturally.

2. **`hw/arm/ipad1.c` - load Linux image in reset path**
   - In `ipad1_cpu_reset()`: before/alongside existing bootrom/iboot/kboot branches, add a branch for `machine->kernel_filename`.
   - Manual loader (simplest, avoids conflict with custom reset/kboot hibernate logic):
     - Load zImage into DRAM (suggest `S5L8930_DRAM_BASE + 0x00008000` / 0x40008000; AUTO_ZRELADDR makes this tolerant).
     - Load initrd near top of DRAM (below 512MB end, page-aligned) and record start/size.
     - Load DTB into DRAM (e.g. 0x44000000 or below initrd) after optionally patching/fixing memory nodes? (better patch source DTS offline; runtime patch possible but extra code).
     - Set CPU regs: `r0=0, r1=~0 (or 0), r2=dtb_pa` (for DTB boot), `PC=kernel_load_addr`.
     - Ensure CPU in SVC, IRQ/FIQ masked, MMU/caches off (already true after cpu_reset).
   - Alternative: integrate `arm_load_kernel()` (`include/hw/arm/boot.h` API: `arm_load_kernel(ARMCPU, MachineState, &arm_boot_info)`) with `binfo.loader_start=S5L8930_DRAM_BASE`, `ram_size=s->board->dram_size`, `board_id=-1`, `skip_dtb_autoload=false`, `nb_cpus=1`. Caveat: arm_load_kernel registers its own reset/write behavior and may conflict with ipad1's custom reset handler/hibernate semantics; manual loader is lower-risk for this fork.

3. **`hw/arm/ipad1.c` - DTB/bootargs handling**
   - If using manual loader: parse `-append` into DTB bootargs (or pass via ATAGS only if no DTB). Prefer DTB since this Linux port uses DTB.
   - Ensure DTB has correct `memory` base (`0x40000000`) and framebuffer/reg reserved-memory addresses (`0x4f700000` base-offset). Best done as a patched DTS shipped alongside run instructions; optional QEMU-side fdt patch would be nicer.

4. **No mandatory device-model additions for UART-shell milestone**
   - UART0 already present (exynos4210 UART) at correct address/IRQ, connected to `serial_hd(0)`.
   - VIC/PL192 x4 already present and daisy-chained.
   - PMGR timer/ticks/watchdog already matches Linux driver.
   - GPIO model exists (not required by DTS boot path).
   - DRAM/SRAM present.

5. **Possible small fixups (only if Linux probes fail)**
   - If Samsung UART driver rejects exynos4210 UART register behavior for "apple,s5l-uart": add small compat shim or use earlycon path only. (Risk: low-medium; exynos4210_uart is same family and used by iOS.)
   - If Linux timer init expects specific PMGR layout beyond implemented regs: extend `s5l8930_pmgr.c` (but current reg map already matches driver exactly).
   - If DTB has no /chosen bootargs and defconfig CMDLINE_EXTEND gives only `console=tty0`: pass `-append` with ttySAC0 and ensure it lands in DTB.
   - If USB nodes cause long probe delays/errors: disable them in DTB for minimal boot (`status="disabled"`).

### B. Linux-side inputs (outside qemu-ios, but required)

1. **Patch DTS for qemu-ios physical map (or provide overlay DTB)**
   - `arch/arm/boot/dts/samsung/s5l8930-apple-n90.dts`:
     - memory: `reg = <0x40000000 0x20000000>;`
     - framebuffer: `reg = <0x4f700000 (640 * 960 * 4)>;` and node name `framebuffer@4f700000`
     - reserved-memory fbmem: `reg = <0x4f700000 ...>`
     - ramoops: `reg = <0x4ffe0000 0x20000>`
   - Optionally add `/chosen { bootargs = "console=ttySAC0,115200 earlycon=apple_s5l,0x82500000 rdinit=/bin/sh panic=-1"; };`

2. **Build kernel**
   - Use `arch/arm/configs/s5l8930_defconfig` (has S5L8930, VIC, CLKSRC_APPLE_S5L8930, SAMSUNG serial console, initramfs, appended DTB support).
   - Build `zImage` and DTB (`s5l8930-apple-n90.dtb`).
   - Ensure console is usable on UART: either DTB chosen bootargs or -append. Consider `CONFIG_CMDLINE_FROM_BOOTLOADER`/EXTEND behavior.

3. **Rootfs**
   - Minimal initramfs (busybox/static /bin/sh as rdinit). No storage driver needed.

### C. Why this should be enough for a UART shell

- CPU matches (Cortex-A8 armv7).
- VIC matches (PL192 x4 at expected addresses).
- Timer/clocksource matches exactly (same MMIO layout and control semantics as `drivers/clocksource/s5l8930.c` expects).
- UART matches address/IRQ and Samsung UART model family; Linux has apple,s5l-uart binding + earlycon.
- RAM is plain DRAM region (no secure-memory carveouts needed beyond DT reserved regions).
- Single core => no SMP/PSCI.
- DT is simple and only requires timer/vic/uart/memory/fixed-clock for early shell.

## 5) Risks / unknowns

1. **DTS physical base mismatch (high confidence issue).** Upstream-in-tree DTS uses 0-based RAM/fb; qemu-ios uses 0x40000000-based DRAM. Must be patched or boot will misplace memory.
2. **No -kernel boot path in qemu-ios (certain).** Requires code changes in `hw/arm/ipad1.c` (+ maybe small header/meson none).
3. **UART compatibility nuance (medium).** qemu-ios uses `exynos4210_uart` (QEMU Exynos4210 model) for S5L8930 UART MMIO; iOS works with it, and Linux uses Samsung tty driver for `apple,s5l-uart`. Register-level quirks are possible but likely manageable.
4. **Earlycon/console naming (low).** Need correct console name (`ttySAC0`) and earlycon (`earlycon=apple_s5l,0x82500000`) because defconfig default cmdline is `console=tty0`.
5. **DTB bootargs merge behavior (low).** `CONFIG_ARM_ATAG_DTB_COMPAT_CMDLINE_EXTEND` means appended/DTB cmdline behavior needs verification; safest to set bootargs in DTB chosen.
6. **USB nodes in DTS may probe-fail (low).** DWC2/phy are modeled partially in qemu-ios but Linux driver expectations may differ; disable in DTB for minimal shell.
7. **Missing storage (expected).** No Apple H2FMI/IOP NAND Linux driver in this tree; use initramfs.
8. **qemu-ios reset semantics (medium for implementation).** `ipad1_cpu_reset()` currently stages kboot/iboot only and always re-copies image; manual Linux loader must fit this model (and avoid arm_load_kernel reset-hook conflicts).
9. **Display/simplefb (low for shell).** qemu-ios display exists and defaults to fb-base 0x4f700000; only relevant if you want framebuffer console. UART shell does not need it.
10. **QEMU base version (medium).** Repo is "QEMU 11.0.5 base" per task; API details (arm_load_kernel signature, boot.h location) match this era, but local build integration may need minor adaptation.

## 6) Effort estimate

- **Minimal UART-shell proof (zImage+DTB+initramfs, patched DTB, manual loader in ipad1.c):** 0.5-1.5 days.
  - 2-4h: add -kernel/-dtb/-initrd/-append handling and manual load path in `hw/arm/ipad1.c`.
  - 1-3h: prepare patched DTS/DTB + initramfs + command line.
  - 2-6h: debug early boot (DTB address/memory map/console/uart quirks).
- **Cleaner integration (arm_load_kernel or reusable boot helper, DTB fixups in QEMU, docs):** 2-4 days.
- **Robust Linux support beyond shell (storage/USB/network, proper DT for qemu-ios devices):** 1-2+ weeks depending on scope.

## 7) Step-by-step work breakdown (concrete)

### Milestone 0 - Inputs ready
- Build/get `zImage` from `archeYR/linux@apple-n90` (`s5l8930_defconfig`).
- Produce `initramfs.cpio.gz` with `/init` or `/bin/sh` as rdinit.
- Create patched DTB from `s5l8930-apple-n90.dts`:
  - memory base -> `0x40000000`.
  - framebuffer/fbmem -> `0x4f700000`.
  - ramoops -> `0x4ffe0000`.
  - add chosen bootargs: `console=ttySAC0,115200 earlycon=apple_s5l,0x82500000 rdinit=/bin/sh panic=-1 loglevel=8`.
  - optionally set usb/usbotg status disabled.

### Milestone 1 - QEMU accepts Linux boot args
Files: `hw/arm/ipad1.c`
- Change boot-source validation in `ipad1_init()` to accept `machine->kernel_filename` (and optional `-dtb/-initrd/-append`).
- Keep mutual exclusion sensible (don't mix kboot/iboot/bootrom/kernel).

### Milestone 2 - Manual Linux loader
Files: `hw/arm/ipad1.c` (and maybe small helpers in same file)
- In `ipad1_cpu_reset()`, add branch:
  - `load_image_targphys(machine->kernel_filename, kernel_load_addr, ram_size - offset)` (or equivalent QEMU loader API).
  - Load DTB blob to a safe aligned DRAM address (e.g. 0x44000000) and pass in `r2`.
  - Load initrd near top of RAM; if using ATAGS-less DTB path, patch DTB initrd fields (or use libfdt helper) / or let arm_load_kernel handle.
  - Set `env->regs[0]=0; env->regs[1]=0xffffffff; env->regs[2]=dtb_addr; cpu_set_pc(...)=kernel_load_addr`.
- Start with `-nographic -serial mon:stdio -d guest_errors,unimp` for bring-up.

### Milestone 3 - First UART output
- Run with earlycon/keep-syms if available.
- If no output: verify UART0 MMIO/IRQ path (exynos4210_uart is already mapped), verify DTB has correct uart node/compat/irq, verify zImage actually executes (add temporary tracing).
- If stuck after "Uncompressing Linux...": check memory map in DTB (0x40000000 base), ATAGS/DTB pointer, initramfs.

### Milestone 4 - Shell in initramfs
- Confirm `/init` runs (`rdinit=/bin/sh`).
- Validate timer ticks/interrupts (shell prompt + `sleep 1`, uptime) - exercises PMGR timer+VIC path.
- Confirm reboot path optionally (`s5l8930_timer_reboot` writes PMGR watchdog regs).

### Milestone 5 - Cleanup (optional)
- Factor boot code so kboot/iboot paths unchanged.
- Consider adding a dedicated `-M iphone4-linux` alias or just document `-M iPhone-4`.
- Add small doc note: patched DTB required because qemu-ios maps RAM at 0x40000000.

## 8) Key evidence (quick reference)

- Machine names / n90 board / boot restriction: `hw/arm/ipad1.c` (`MACHINE_TYPE_NAME("iPhone-4")`, `a4_n90`, `ipad1_init` requires one of iboot/bootrom/kboot, `ipad1_cpu_reset` handles only those).
- Memory/IRQ map: `include/hw/arm/s5l8930.h` (`DRAM_BASE=0x40000000`, UART_BASE=0x82500000, VIC_BASE=0xbf200000, PMGR_BASE=0xbf100000`, IRQ_TIMER0=0x06, IRQ_UART(n)=0x16+n).
- PMGR timer semantics: `hw/arm/s5l8930_pmgr.c` (24MHz ticks at 0x2000/0x2004, EVT count/state at 0x2008/0x2010, EVT_STATE_START/UPDATE bits 0/1, IRQ on expiry, watchdog).
- UART wiring: `hw/arm/ipad1.c` uses `exynos4210_uart_create(S5L8930_UART_BASE(i), ..., serial_hd(i), ipad1_irq(s, S5L8930_IRQ_UART(i)), true)`.
- Linux DTS expects: VICs 0xbf200000.., timer 0xbf102000 irq 0x6, uart0 0x82500000 irq 0x16, RAM 0x0 (mismatch), simplefb 0x0f700000 (mismatch) - `arch/arm/boot/dts/samsung/s5l8930*.dts*`.
- Linux timer driver matches PMGR: `drivers/clocksource/s5l8930.c` (ticks at base+0/+4, count/ctrl at +0x8/+0x10, RUN/UPDATE bits).
- Linux console driver supports apple,s5l-uart: `drivers/tty/serial/samsung_tty.c` (OF_EARLYCON_DECLARE + compatible).
- Linux defconfig: `s5l8930_defconfig` (ARM_VIC/PLAT_SAMSUNG via mach Kconfig select, APPENDED_DTB/ATAGS/AUTO_ZRELADDR, SERIAL_SAMSUNG_CONSOLE, INITRD, CMDLINE="console=tty0" EXTEND).
