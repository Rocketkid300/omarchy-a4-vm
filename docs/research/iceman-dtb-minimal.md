# Minimal DTB for qemu-ios `-M iPhone-4` (S5L8930 / n90ap) — Linux initramfs shell

**Scope:** research only (no VM/disk/source changes). Sources inspected from GitHub raw/API and local read-only project docs.

**Primary sources (cited)**
- `archeYR/linux` branch `apple-n90` (commit `8e79d535d2068ae9b9475d2e6850a6edd67fad5b`):
  - `arch/arm/boot/dts/samsung/s5l8930.dtsi` (fetched 2026-12-30)
  - `arch/arm/boot/dts/samsung/s5l8930-apple-n90.dts`
  - `arch/arm/configs/s5l8930_defconfig`
  - `drivers/clocksource/s5l8930.c`
  - `drivers/tty/serial/samsung_tty.c`
  - `arch/arm/mach-s5l8930/mach-s5l8930.c`
- `blake-lucas/qemu-ios` `main`:
  - `hw/arm/ipad1.c`
  - `include/hw/arm/s5l8930.h`
  - `hw/arm/s5l8930_pmgr.c`
- Local context (read-only): `docs/research/qemu-ios-a4-linux-plan.md` in this project.

## 1) What the upstream archeYR DTS assumes (and why it cannot be used as-is on qemu-ios)

`arch/arm/boot/dts/samsung/s5l8930-apple-n90.dts` (`apple-n90`):
- `memory@0 { reg = <0 0x20000000>; };` — RAM base **0x00000000**, size 512 MiB.
- `chosen` has `simple-framebuffer` at `0x0f700000` and reserved `fbmem@f700000` / `ramoops@ffe0000` (all 0-based).
- No `/chosen/bootargs`.

`arch/arm/boot/dts/samsung/s5l8930.dtsi` provides the minimal SoC nodes we need:
- CPU: `arm,cortex-a8` (`cpus/cpu@0`).
- VICs (PL192) at `0xBF200000/0x1000`, `0xBF210000`, `0xBF220000`, `0xBF230000` (`interrupt-controller`, `#interrupt-cells = <1>`).
- Timer: `compatible = "apple,s5l8930-timer"`, reg `0xBF102000 0x4000`, IRQ `0x6` on VIC0, clock `osc24M` (24 MHz fixed clock).
- UART0: `compatible = "apple,s5l-uart"`, reg `0x82500000 0x1000`, `reg-io-width = <4>`, IRQ `0x16` on VIC0, clock `osc24M`.
- Also present but **not needed / risky for minimal boot**: `usbphy@86000000` (`apple,s5l8702-otgphy`) and `usbotg_hs@86100000` (`apple,s5l87xx-usb`, IRQ 0xd).

### qemu-ios physical map (must match DTB)

From `include/hw/arm/s5l8930.h` (`blake-lucas/qemu-ios`):
- `S5L8930_DRAM_BASE = 0x40000000` (line 15), `S5L8930_DRAM_SIZE = 0x10000000` (256 MiB constant; board overrides actual size).
- `S5L8930_SRAM_BASE = 0x84000000`, size `0x00040000`.
- `S5L8930_UART_BASE(n) = 0x82500000 + n*0x100000` (line 23).
- `S5L8930_VIC_BASE(n) = 0xbf200000 + n*0x10000`, `S5L8930_VIC_COUNT = 4` (lines 60-62).
- `S5L8930_PMGR_BASE = 0xbf100000`, `S5L8930_PMGR_SIZE = 0x8000` (lines 57-58).
- `S5L8930_IRQ_UART(n) = 0x16 + n` (line 122), `S5L8930_IRQ_TIMER0 = 0x06` (line 115).

From `hw/arm/ipad1.c`:
- iPhone 4 board `a4_n90`: `.dram_size = 0x20000000` (512 MiB), `.desc = "iPhone 4 (N90AP, S5L8930)"` (lines ~286-295). Machine registered as `-M iPhone-4` (`MACHINE_TYPE_NAME("iPhone-4")`, class_data `&a4_n90`, ~line 2716).
- DRAM RAM is mapped at `S5L8930_DRAM_BASE` (`0x40000000`) and aliased/mirrored again at `S5L8930_DRAM_BASE + s->board->dram_size` (line ~1362-1375). For n90 that mirror is at `0x60000000` (512 MiB up, same DRAM bytes). (Comment mentions "256 MiB up" — true for 256 MiB boards, but code uses `board->dram_size`.)
- Framebuffer default property: `qdev_prop_set_uint64(dev, "fb-base", 0x4f700000);` (line ~1525). This is inside the 0x40000000-based DRAM window (`0x40000000 + 0x0f700000`).
- `ipad1_init()` rejects anything except exactly one of `iboot=`, `bootrom=`, or `kboot=` (line ~1338): `error_report("ipad1: specify exactly one of iboot=, bootrom=, or kboot=");` — **there is no `-kernel/-dtb/-initrd/-append` path today**.
- `ipad1_cpu_reset()` loads kboot and enters with `s->cpu->env.regs[0] = bootargs_pa; cpu_set_pc(cs, entry_pa);` (kboot path) / for iboot sets PC to `0x5ff00000` with r0-r3 cleared by reset; this is **not** the Linux ARM DT boot register contract.

**Conclusion:** the DTS must be rebased to DRAM at `0x40000000`. The framebuffer/ramoops offsets from the 0-based DTS become `+0x40000000` (or the nodes should be disabled for a UART-only initramfs shell).

## 2) Complete minimal proposed DTS (standalone)

This is a single self-contained DTS (no `#include` of `s5l8930.dtsi`) that keeps only what qemu-ios models and what early Linux boot needs: RAM, CPUs, VIC0-3, PMGR timer, 24 MHz fixed clock, UART0. USB and simplefb/ramoops are omitted/disabled.

Save as: `s5l8930-apple-n90.qemu-ios-min.dts`

```dts
// SPDX-License-Identifier: GPL-2.0
/*
 * Minimal DTS for qemu-ios -M iPhone-4 (S5L8930 / apple,n90).
 * Based on archeYR/linux apple-n90:
 *   arch/arm/boot/dts/samsung/s5l8930.dtsi
 *   arch/arm/boot/dts/samsung/s5l8930-apple-n90.dts
 *
 * Adjusted for qemu-ios physical memory map:
 *   DRAM base  = 0x40000000 (S5L8930_DRAM_BASE, hw/arm/ipad1.c / s5l8930.h)
 *   DRAM size  = 0x20000000 (512 MiB, a4_n90.dram_size)
 *
 * Intentionally omitted/disabled for a UART initramfs shell:
 *   - simple-framebuffer / fbmem (would need 0x4f700000 on qemu-ios; not needed)
 *   - ramoops (would need 0x4ffe0000 on qemu-ios; not needed)
 *   - usbphy / usbotg_hs (probe-risky; not needed for shell)
 */
/dts-v1/;

/ {
	#address-cells = <1>;
	#size-cells = <1>;

	model = "Apple iPhone 4 (qemu-ios minimal)";
	compatible = "apple,n90", "samsung,s5l8930";
	chassis-type = "handset";

	chosen {
		/*
		 * Bootargs handling (important):
		 * - archeYR defconfig (arch/arm/configs/s5l8930_defconfig) sets
		 *   CONFIG_CMDLINE="console=tty0" and CONFIG_CMDLINE_EXTEND=y, and also
		 *   CONFIG_ARM_ATAG_DTB_COMPAT=y +
		 *   CONFIG_ARM_ATAG_DTB_COMPAT_CMDLINE_EXTEND=y. That can append the
		 *   built-in "console=tty0" after DTB bootargs, making tty0 the preferred
		 *   console and hiding the UART shell.
		 * - For a reliable UART shell, either (a) rebuild kernel with
		 *   CONFIG_CMDLINE_FROM_BOOTLOADER=y (or remove EXTEND), or (b) pass a
		 *   Linux cmdline via the loader's -append/DTB patch path that ends up
		 *   last. If qemu-ios gains -append support, prefer -append and/or patch
		 *   DTB bootargs there.
		 * - Keep ttySAC0 last here; if the kernel config still appends console=tty0,
		 *   rebuild config as noted above.
		 */
		bootargs = "earlycon=apple_s5l,0x82500000 console=ttySAC0,115200 rdinit=/bin/sh panic=-1 loglevel=8";
		stdout-path = "serial0:115200n8";
	};

	aliases {
		serial0 = &uart0;
	};

	memory@40000000 {
		device_type = "memory";
		reg = <0x40000000 0x20000000>;
	};

	cpus {
		#address-cells = <1>;
		#size-cells = <0>;

		cpu@0 {
			device_type = "cpu";
			compatible = "arm,cortex-a8";
			reg = <0>;
		};
	};

	soc {
		compatible = "simple-bus";
		#address-cells = <1>;
		#size-cells = <1>;
		ranges;

		vic0: interrupt-controller@bf200000 {
			compatible = "arm,pl192-vic";
			interrupt-controller;
			#interrupt-cells = <1>;
			reg = <0xbf200000 0x1000>;
		};

		vic1: interrupt-controller@bf210000 {
			compatible = "arm,pl192-vic";
			interrupt-controller;
			#interrupt-cells = <1>;
			reg = <0xbf210000 0x1000>;
		};

		vic2: interrupt-controller@bf220000 {
			compatible = "arm,pl192-vic";
			interrupt-controller;
			#interrupt-cells = <1>;
			reg = <0xbf220000 0x1000>;
		};

		vic3: interrupt-controller@bf230000 {
			compatible = "arm,pl192-vic";
			interrupt-controller;
			#interrupt-cells = <1>;
			reg = <0xbf230000 0x1000>;
		};

		timer0: timer@bf102000 {
			compatible = "apple,s5l8930-timer";
			reg = <0xbf102000 0x4000>;
			clocks = <&osc24M>;
			interrupt-parent = <&vic0>;
			interrupts = <0x6>;
		};

		uart0: serial@82500000 {
			compatible = "apple,s5l-uart";
			reg = <0x82500000 0x1000>;
			reg-io-width = <4>;
			id = <0>;
			interrupt-parent = <&vic0>;
			interrupts = <0x16>;
			clocks = <&osc24M>;
			clock-names = "uart";
			status = "okay";
		};
	};

	clocks {
		#address-cells = <1>;
		#size-cells = <1>;
		ranges;

		osc24M: osc24M {
			#clock-cells = <0>;
			compatible = "fixed-clock";
			clock-frequency = <24000000>;
		};
	};
};
```

### Optional moved-address variant (if you want simplefb/ramoops instead of disabling)

If you want to keep the original nodes, rebase them by +`0x40000000` (qemu-ios DRAM base) and keep them inside 512 MiB (`0x40000000..0x60000000`):

```dts
/* inside /chosen { #address-cells=<1>; #size-cells=<1>; ranges; ... } */
framebuffer@4f700000 {
	compatible = "simple-framebuffer";
	reg = <0x4f700000 (640 * 960 * 4)>; /* 0x00258000 bytes, ends 0x4f958000 */
	width = <640>;
	height = <960>;
	stride = <(640 * 4)>;
	format = "x8r8g8b8";
};

/* inside / { reserved-memory { #address-cells=<1>; #size-cells=<1>; ranges; ... } } */
fbmem: fbmem@4f700000 {
	reg = <0x4f700000 (640 * 960 * 4)>;
	no-map;
};
ramoops: ramoops@4ffe0000 {
	compatible = "ramoops";
	reg = <0x4ffe0000 0x20000>; /* 128 KiB, ends 0x50000000 */
	record-size = <0x4000>;
	console-size = <0x4000>;
};
```

**Do not use the original 0-based addresses (`0x0f700000`, `0x0ffe0000`) on qemu-ios** — they would point at physical 0 / nonexistent RAM (DRAM starts at 0x40000000). qemu-ios's own display default fb base is `0x4f700000` (`hw/arm/ipad1.c:1525`), which matches the moved address.

## 3) dtc compile command / kernel-build-produced DTB

### Standalone compile (recommended for quick iteration)

```sh
dtc -I dts -O dtb -o s5l8930-apple-n90.qemu-ios-min.dtb s5l8930-apple-n90.qemu-ios-min.dts
```

Useful checks:

```sh
dtc -I dtb -O dts s5l8930-apple-n90.qemu-ios-min.dtb | less   # decompile/inspect
fdtdump s5l8930-apple-n90.qemu-ios-min.dtb | grep -E "memory|bootargs|serial@|timer@|framebuffer|ramoops"
```

### If building from the archeYR kernel tree

The kernel build produces DTBs via `make ... dtbs` (from the `arch/arm/boot/dts/` rules). A typical out-of-tree/cross build:

```sh
make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- s5l8930_defconfig
# optional: tune config (see bootargs note below)
make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- -j$(nproc) zImage dtbs
```

The in-tree DTS would be `arch/arm/boot/dts/samsung/s5l8930-apple-n90.dts` (and it includes `s5l8930.dtsi`). For qemu-ios you would either edit that DTS to the 0x40000000 map or compile the standalone DTS above with `dtc` (simpler; no kernel rebuild needed for DTB changes).

## 4) Appended-DTB vs separate `-dtb`, and required `r2` value

### ARM Linux boot register contract (relevant to zImage/DTB)

For an ARMv7 Linux kernel entered in ARM state with MMU off:
- `r0 = 0`
- `r1 = 0` (or an ARM machine number for legacy ATAGS boards; for DT boot use 0 / all-bits-set is not used by modern DT path)
- `r2 = physical address of DTB blob in RAM` (or ATAGS pointer for legacy boot)

The DTB physical address in `r2` must point to a valid flattened device tree blob (`fdt_magic 0xd00dfeed`) in memory that remains intact when the kernel decompresses/boots.

### What the archeYR `s5l8930_defconfig` enables

From `arch/arm/configs/s5l8930_defconfig` (`apple-n90`):
- `CONFIG_ARM_APPENDED_DTB=y` (line ~531)
- `CONFIG_ARM_ATAG_DTB_COMPAT=y` (532)
- `# CONFIG_ARM_ATAG_DTB_COMPAT_CMDLINE_FROM_BOOTLOADER is not set` (533)
- `CONFIG_ARM_ATAG_DTB_COMPAT_CMDLINE_EXTEND=y` (534)
- `CONFIG_CMDLINE="console=tty0"` (535)
- `# CONFIG_CMDLINE_FROM_BOOTLOADER is not set` (536)
- `CONFIG_CMDLINE_EXTEND=y` (537)
- `CONFIG_AUTO_ZRELADDR=y` (541)
- `CONFIG_ARM_VIC=y`, `CONFIG_ARM_VIC_NR=4`; `CONFIG_SERIAL_SAMSUNG=y`, `CONFIG_SERIAL_SAMSUNG_CONSOLE=y`, `CONFIG_SERIAL_EARLYCON=y`; `CONFIG_CLKSRC_APPLE_S5L8930=y`.

### Behavior / recommendation

- **Separate DTB (`-dtb`) — preferred for qemu bring-up.** Load `zImage` and DTB as separate blobs in DRAM; enter kernel with `r0=0, r1=0, r2=<physical DTB address>`. This makes DT iteration trivial (`dtc` only). `CONFIG_ARM_APPENDED_DTB=y` does not prevent separate-DTB boot.
- **Appended DTB (`cat zImage s5l8930-apple-n90.qemu-ios-min.dtb > zImage+dtb`) — supported by config.** With `CONFIG_ARM_APPENDED_DTB=y`, the ARM decompressor can discover an appended DTB. This is useful when a bootloader cannot pass `r2`. However, with appended DTB and ATAG_DTB_COMPAT enabled, cmdline handling follows the ATAG/compat rules below.
- **`r2` requirement (manual qemu-ios loader):** set `r2` to the DTB physical address (e.g. place DTB at `0x44000000` or another free DRAM address above kernel/initrd as arranged). `r0` must be 0. `r1` should be 0/~0 for DT boot (machine type is ignored when DTB is present). `PC`/entry = zImage load address (or the zImage entry point in RAM). MMU/caches off, SVC/IRQ/FIQ masked (qemu-ios already resets CPU this way).
- **Do not pass iBoot/XNU boot-args in `r0`.** qemu-ios kboot currently sets `r0 = bootargs_pa` and jumps to an iOS entry (`hw/arm/ipad1.c` ~line 888-890) — that is wrong for Linux.

### Bootargs gotcha (must handle for UART shell)

With the current defconfig (`CMDLINE_EXTEND=y` + `ARM_ATAG_DTB_COMPAT_CMDLINE_EXTEND=y` and built-in `console=tty0`), the kernel may append `console=tty0` to the command line. If `console=tty0` ends up last, it becomes the preferred console and you lose the UART shell. Mitigations (pick one):

1. **Change kernel config for qemu bring-up:** `CONFIG_CMDLINE_FROM_BOOTLOADER=y` (and/or disable `CONFIG_ARM_ATAG_DTB_COMPAT_CMDLINE_EXTEND`), set `CONFIG_CMDLINE="console=ttySAC0,115200 earlycon=apple_s5l,0x82500000"` if desired.
2. **Ensure loader-provided cmdline wins as the final argument:** when qemu-ios adds `-append`, inject the DTB `/chosen/bootargs` (or ATAGS cmdline, depending on path) so `console=ttySAC0,115200` is the *last* console=.
3. **Temporary DTS-side workaround:** keep `console=ttySAC0,115200` last in `/chosen/bootargs` and rebuild with a config that does not append `console=tty0` after it. (Do not rely on workaround #3 unless you have verified the final merged cmdline.)

The DTS above sets a safe UART-first bootargs string and `stdout-path`; still verify the effective cmdline in `/proc/cmdline` once booted.

## 5) qemu-ios changes needed before this DTS can be booted

qemu-ios `main` currently cannot boot Linux (`hw/arm/ipad1.c:1338-1341` allows only `iboot`/`bootrom`/`kboot`). Minimum delta (see also local `docs/research/qemu-ios-a4-linux-plan.md`):

1. Accept `-kernel`/`-dtb`/`-initrd`/`-append` (or equivalent properties) in `ipad1_init()`.
2. In `ipad1_cpu_reset()`, load zImage into DRAM (e.g. `0x40008000` / `S5L8930_DRAM_BASE + 0x8000` — compatible with `CONFIG_AUTO_ZRELADDR=y`), load initrd near top of RAM, load DTB at a known free DRAM address.
3. Set registers for DT boot: `r0=0, r1=0 (or ~0), r2=dtb_pa`, `PC=kernel_load_pa`, CPU in SVC/MMU off/caches off (already the reset state).
4. Pass `-append` into DTB `/chosen/bootargs` (or provide ATAGS) — but prefer DTB bootargs since this port is DT-first.

Without these code changes, no DTS will boot on qemu-ios.

## 6) What can/cannot work with qemu-ios (for this DTS)

| Item | Status on qemu-ios | Notes |
|---|---|---|
| Cortex-A8 CPU (`-M iPhone-4`) | **Works** | `mc->default_cpu_type = ARM_CPU_TYPE_NAME("cortex-a8")`, single core (`hw/arm/ipad1.c` class/init). |
| DRAM at `0x40000000`, 512 MiB | **Works** | `a4_n90.dram_size=0x20000000`, mapped at `S5L8930_DRAM_BASE` (`ipad1.c:1362-1369`, `s5l8930.h:15`). |
| DRAM mirror 0x60000000 | **Works / exists** | Alias of same RAM (`ipad1.c:1370-1375`); not required by Linux DT. |
| PL192 VIC0-3 at `0xBF200000..0xBF230000` | **Works** | `pl192_manual_init`, daisy-chained VIC3->VIC2->VIC1->VIC0->CPU (`ipad1.c:1443-1461`); matches DTS and `CONFIG_ARM_VIC=y`. |
| PMGR 24 MHz ticks + event timer0 at `0xBF102000` (DT reg) / PMGR base `0xBF100000` | **Works** | `s5l8930_pmgr.c` implements TICKS_LO/HI (`+0x2000/+0x2004`), EVT_COUNT/STATE (`+0x2008/+0x2010`), RUN/UPDATE bits; `drivers/clocksource/s5l8930.c` uses same offsets. Wired to `S5L8930_IRQ_TIMER0` (`ipad1.c:1500-1501`). |
| UART0 `apple,s5l-uart` at `0x82500000`, IRQ `0x16` | **Likely works (high confidence)** | qemu-ios creates Exynos4210 UARTs at `S5L8930_UART_BASE(n)`, IRQ `S5L8930_IRQ_UART(n)` (`s5l8930.h:23,122`); `serial_hd(0)` is wired. Linux has `apple,s5l-uart` binding + earlycon (`samsung_tty.c:2654/2863`). Register-level quirks possible but low risk. |
| Fixed 24 MHz clock node | **Works (DT-only)** | No qemu device needed; kernel reads `clock-frequency`. |
| `simple-framebuffer` at `0x4f700000` | **Works if moved** | qemu-ios display fb base default is `0x4f700000` (`ipad1.c:1525`). Original 0-based `0x0f700000` is wrong for qemu-ios. Not required for UART shell. |
| `ramoops` at `0x4ffe0000` | **DT-only / harmless if moved** | No qemu device needed; must be inside RAM (512 MiB ends at `0x50000000`, so `0x4ffe0000+0x20000` fits). |
| USB PHY/OTG (`apple,s5l8702-otgphy`, `apple,s5l87xx-usb`) | **Do not rely on; disable** | qemu-ios models USB PHY/OTG (Synopsys DWC OTG reused from iPod touch models; see `ipad1.c` USB setup ~1640+), but Linux DT compatible/driver expectations may differ and probe can hang. Not needed for initramfs shell. |
| SMP/PSCI/GIC/ARM generic timer | **N/A / absent** | Not modeled; DTS must not declare them (it doesn't). Single-core Cortex-A8 only. |
| Storage (H2FMI/SDIO/NAND boot/rootfs) | **Not usable for Linux rootfs** | qemu-ios has NAND/SDIO/H2FMI models for iOS bring-up, but archeYR Linux path has no usable rootfs driver path here; use initramfs. |
| `-kernel/-dtb/-initrd/-append` boot | **Cannot work today** | qemu-ios explicitly rejects non-iboot/bootrom/kboot inputs (`ipad1.c:1338-1341`). Needs loader code. |
| Kboot/XNU bundle path | **Works, but not Linux** | Existing path loads iOS kboot bundle and sets r0=bootargs_pa, PC=entry_pa (`ipad1.c` kboot reset path). |

## 7) Suggested qemu command shape (after qemu-ios gains Linux loader support)

```sh
qemu-system-arm -M iPhone-4 \
  -kernel arch/arm/boot/zImage \
  -dtb s5l8930-apple-n90.qemu-ios-min.dtb \
  -initrd initramfs.cpio.gz \
  -append "earlycon=apple_s5l,0x82500000 console=ttySAC0,115200 rdinit=/bin/sh panic=-1 loglevel=8" \
  -nographic -serial mon:stdio
```

Notes:
- `-serial mon:stdio` is appropriate because qemu-ios wires `serial_hd(0)` to UART0 (`exynos4210_uart_create(...)` in `ipad1.c`).
- If cmdline ends up containing an appended `console=tty0` (defconfig behavior), fix kernel config as described in §4.
- If you need framebuffer console instead of UART shell, keep `simple-framebuffer` at `0x4f700000` and ensure qemu-ios display is enabled; but the requested goal is UART initramfs shell.

## 8) Evidence checklist (quick)

- `apple,n90` + `samsung,s5l8930` compatible / UART0+VIC+timer/osc24M nodes: `archeYR/linux apple-n90` `s5l8930.dtsi`, `s5l8930-apple-n90.dts`.
- DRAM base 0x40000000 / UART base+IRQ / VIC base+count / PMGR base: `blake-lucas/qemu-ios` `s5l8930.h:15-23,57-62,115-122`.
- n90 512 MiB + `-M iPhone-4`: `qemu-ios` `ipad1.c` `a4_n90` (~286-340) and machine type (~2716).
- No Linux kernel boot path: `qemu-ios` `ipad1.c:1338-1341`.
- Timer MMIO contract matches: `s5l8930_pmgr.c` (TICKS/EVT/WDOG offsets) vs `drivers/clocksource/s5l8930.c` (+0x0/+0x4/+0x8/+0x10/+0x20/+0x24/+0x2c).
- Earlycon name: `samsung_tty.c:2863` `OF_EARLYCON_DECLARE(s5l, "apple,s5l-uart", apple_s5l_early_console_setup)`.
