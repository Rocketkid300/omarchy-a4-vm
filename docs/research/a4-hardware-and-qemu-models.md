# A4 (S5L8930 / n90ap iPhone 4 GSM) vs QEMU — evidence report (<=1000w)

Read-only recon; no sudo; no ~/Projects/omarchy-a4-vm writes. Labels: **verified**=source read, **inferred**=reasoned, **unverified**=not code-confirmed.

## Sources (verified)
- archeYR/linux `apple-n90` (raw): `arch/arm/boot/dts/samsung/s5l8930{.dtsi,-apple-n90.dts}`, `arch/arm/configs/s5l8930_defconfig` (Linux/arm 6.17.0-rc1 header), `drivers/clocksource/s5l8930.c`, `drivers/phy/samsung/phy-s5l8702-usb2.c`. https://github.com/archeYR/linux/tree/apple-n90
- blake-lucas/qemu-ios (fork of samhenrigold/qemu-ios, pushed 2026-12-14, `VERSION`=11.0.5, GPLv2 COPYING noted in prior analysis): `hw/arm/ipad1.c`, `include/hw/arm/s5l8930.h`, `hw/arm/Kconfig`, `docs/n90/README.md`, `docs/ipad1/README.md`. https://github.com/blake-lucas/qemu-ios
- devos50/qemu-ios (older, parent qemu/qemu, default `ipod_touch_2g`): no `s5l8930*`/`ipad1` in hw/arm (**verified absence**). https://github.com/devos50/qemu-ios
- Chestnut (frontend on qemu-ios engine, GPL-2.0, fork of samhenrigold/LightTouchMac). https://github.com/blake-lucas/Chestnut
- archeYR/openiBoot (`plat-a4/*`, `actions.c`, `plat-a4/includes/hardware/a4.h`, README warns A4 NAND-write unsafe). https://github.com/archeYR/openiBoot
- atoll-os/iphone4-linux (project claim). https://github.com/atoll-os/iphone4-linux
- Prior local: `/tmp/opencode/research/a4-hardware/analysis.md`; Apple Wiki CF-blocked (facts below = medium confidence, prior-cited).

## 1) S5L8930 block inventory
CPU/SoC (medium): Cortex-A8 “Hummingbird” ARMv7, 1GHz (800MHz on iPhone4/iPT4G), L1 32K/32K, L2 512K, PVR SGX535@200MHz, 45nm; Bootrom 574.4, limera1n/SHAtter; iPhone4 512MB DDR.

| Block (addr/key) | archeYR apple-n90 | qemu-ios A4 model | verdict |
|---|---|---|---|
| CPU | `arm,cortex-a8` (DTS) | Cortex-A8 board `ipad1.c` | declared/emulated |
| RAM 512MB | `reg=<0 0x20000000>` + fbmem/ramoops | `a4_n90.dram_size=0x20000000`; DRAM 0x40000000 + mirror 0x50000000 + low-page alias (`s5l8930.h`,`ipad1.c`) | OK/OK |
| Bootrom/iBoot | none | none; loads K48KBOOT bundle (MMU off, r0=bootargs_pa, PC=entry) | missing/missing |
| VIC | 4x PL192 @0xBF200000..230000; `CONFIG_ARM_VIC=y NR=4` | PL192 x4 daisy-chained | verified |
| Timer (console-adjacent) | `apple,s5l8930-timer` @0xBF102000 irq0x6, 24MHz; `drivers/clocksource/s5l8930.c` | PMGR event timer0/1 (`s5l8930_pmgr.c`) | driver/emulated |
| UART debug | `apple,s5l-uart` @0x82500000, reg-io-width4, VIC0 irq 0x16, id0; `CONFIG_SERIAL_SAMSUNG_CONSOLE=y` | UART modeled (6 UARTs) | verified (UART0 console) |
| PMGR/PLL/clocks | only fixed osc24M; no PMGR node | `s5l8930_pmgr.c` APLL/MPLL/POWER_ID/gates/WDT/reset | **Linux missing** / emulated |
| GPIO | — | `s5l8930_gpio.c` | missing/emulated |
| I2C | — | `s5l8930_i2c.c` + D1815,TCA6408,LTC4099,CS42L58/61,AK8973/5,LIS302DL,TSL25x1,L3G4200D,CD3272,HDQ | missing/emulated |
| SPI | — | `ipod_touch_spi.c` (NOR/touch/baseband) | missing/emulated |
| PMU D1815 | — | D1815+LTC4099+HDQ (`docs/n90`) | missing/emulated |
| USB OTG+PHY | `apple,s5l8702-otgphy`@0x86000000 + `apple,s5l87xx-usb`@0x86100000 peripheral; `CONFIG_USB_DWC2_PERIPHERAL=y`, `CONFIG_PHY_S5L8702_USB2=y`, phy driver exists | `ipod_touch_usb_otg/phys.c`, TCP USB bridge, EHCI/OHCI | partial/emulated |
| DMA/CDMA/AES/SHA1/PKE | — | `s5l8930_cdma/dart/sha1 + aes` | missing/emulated |
| NAND H2FMI/IOP | — (A4 NAND unsafe in openiBoot) | `s5l8930_h2fmi/iop/iop_core.c`, nand-image, NOR SPI | missing/emulated (iOS-tuned) |
| Display | simplefb @0x0f700000 640x960x32 | `s5l8930_display.c` (pipe0+CLCD+RGBOUT/TVOUT+DART2) + `ipod_touch_mipi_dsi.c` | simplefb only / real-ish |
| GPU | — | no SGX535 HW; host GLES guest-service bridge only | missing/non-faithful |
| Touch (Zephyr2/N1) | — | `ipod_touch_multitouch.c` (`mt_profile_n81`) | missing/emulated |
| Audio (CS42L61) | — | i2s+cs42l58+amp/piezo | missing/emulated |
| Sensors | — | LIS/L3G/AKM/TSL modeled | missing/emulated |
| Wi‑Fi/BT BCM4329 | — | SDIO + BCM stub (`bcm_fullmac.c`), BT UART | missing/stub |
| Baseband X-GOLD 618 | — | `s5l8930_bbspi.c`, `ios_baseband` hooks (n90 bb_ifx=2) | irrelevant/partial |
| Camera/ISP/VXD | — | isp/jpeg/vxd/h264 blocks present | missing/emulated |

## 2) `qemu-system-arm 11.2 -M virt -cpu cortex-a7` baseline
**Provides (inferred, high confidence, QEMU 11.x virt):** GICv2, ARM generic timer, PL011 UART, virtio-mmio/pci, PCIe ECAM, PSCI, fw_cfg, PL031 RTC, gpio-poweroff/reset, pflash, virtio blk/net/rng/gpu; generic DTB.  
**Missing for A4 fidelity (verified mismatch):** no Apple VIC/PMGR/s5l-uart/s5l8930-timer, no DWC2@0x86100000+PHY@0x86000000, no MIPI DSI/CLCD pipe, no H2FMI/IOP/NOR, no CDMA/AES/SHA1/PKE, no D1815 PMU, no Zephyr2 touch, no BCM4329/baseband. `cortex-a7` != A4 Cortex-A8 but ARMv7-compatible. Good generic ARMv7 target; not A4 hardware.

## 3) Chestnut / qemu-ios forks (S5L8930 path)
- **blake-lucas/qemu-ios** (main): QEMU 11.0.5 base; machines incl `iPhone-4` (n90ap), `iPod-Touch-4G` (n81), `ipad1` (k48) — A4 S5L8930 (`README`, `ipad1.c`). Kconfig `IPAD1` selects IPOD_TOUCH_2G+PL192+USB OHCI+HID+EXYNOS4+IOS_BASEBAND. S5L8930 files verified: pmgr/cdma/dart/display/dmc/gpio/h2fmi/hdq/i2c/i2s/iop/iop_core/isp/ltc4099/sha1/sdio/bbspi. Board data (`ipad1.c`): n90 512MB, board_id 0, Wi‑Fi "P=N90 V=u", N1 touch, CS42L61+Mikey, HDQ bq27540, BT uart3, baseband IFX on spi2.
- **Boot:** K48KBOOT bundle direct to DRAM; no bootrom/iBoot (`ipad1.c` comments). Linux DT/zImage boot path absent.
- **devos50/qemu-ios:** older iPod2G-line, no A4. **Chestnut:** product/frontend, same engine.
- **Port to QEMU 11.2:** **M overall**. Base delta small (11.0.5->11.2). **S/M** to run Linux to UART on local fork: add `-kernel/-dtb/-initrd/-append` (DTB/ATAGS), map to archeYR DTS addrs, keep/trim guest-services. **M/L** for faithful/maintainable machine: Linux-grade storage (IOP/H2FMI iOS-tuned), PMU/input/display polish, DT alignment, upstream churn. SGX/baseband/Wi‑Fi firmware remain out of scope.

## 4) Real A4 boot needs (n90ap)
- **openiBoot (verified):** iPhone4 build (`PLATFORM=IPHONE4`, `MACH_ID=3563`); A4 NAND-write unsafe. `boot_linux()` (actions.c): ATAGS @`0x100`, initrd copied to `INITRD_LOAD` (A4=`RAMStart+0x08000000`=0x48000000), kernel exec at loaded addr (maps RAMStart 0x40000000->MemoryStart 0), jumps `r0=0,r1=mach_type,r2=0x100`; menu.lst loads zImage+initrd from HFS. No DTB path seen. (a4.h: iPhone4 RAM 0x40000000-0x60000000).
- **archeYR kernel (verified):** minimal DTS = CPU, 512MB, VICx4, UART0@82500000 (Samsung console), timer@BF102000, osc24M, S5L8702 PHY + S5L87xx DWC2 peripheral, simplefb 640x960, ramoops. No PMGR/GPIO/I2C/SPI/PMU/NAND/DSI/touch/audio/sensors/Wi‑Fi/BT/SGX nodes. => early console/framebuffer plausible; usable phone userspace not (inferred).
- **atoll-os/iphone4-linux (unverified claim):** says limera1n/openiBoot boot of archeYR/apple-n90 mainline-style kernel; DRM/KMS SGX535 (pixman Sway), fb fallback, N1 touch, BCM4329 SDIO Wi‑Fi, buttons/PMU/backlight/ADC/battery/USB power/accel, Sxmo on RAM squashfs; needs IPSW-extracted fw; patches atop apple-n90; zImage loaded @0x04000000. Not code-audited/reproduced here.

## 5) Roadmap
**A. Accurate A4 QEMU (fastest dev loop):** A1 (S) fork blake-lucas/qemu-ios, build `-M iPhone-4` n90. A2 (S/M) add Linux boot (`-kernel/-dtb/-initrd/-append`), DTB/ATAGS handoff, reuse DRAM/VIC/UART/timer/USB/DSI models. A3 (M) align DT to archeYR, serial console, virtio-blk for rootfs (non-faithful). A4 (L) faithful storage/input/power (H2FMI/IOP/PMU/touch); no SGX.  
**B. Real iPhone 4:** B1 limera1n+pwned DFU->openiBoot, UART console, no NAND writes. B2 boot archeYR zImage+initramfs (DTB/ATAGS as supported). B3 add PMGR/GPIO/PMU/touch/SDIO Wi‑Fi/backlight/battery drivers. B4 userspace: 512MB+no safe NAND => RAM squashfs/USB root; Omarchy A (>=5GB, 3.5GB root) **storage/RAM-tight, unverified**; software rendering only.

**Judgment:** qemu-ios already has the richest S5L8930 peripheral model; repurposing it for Linux boot (M) beats reimplementation (L). Real-hardware blocker is missing Apple peripheral drivers + safe storage, not CPU boot.
