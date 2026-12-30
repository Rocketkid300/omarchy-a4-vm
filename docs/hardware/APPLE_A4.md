# Apple A4 / S5L8930 (`n90ap`)

<div class="a4-meta-bar">
  <span><strong>Board in qemu-ios:</strong> <code>a4_n90</code> (<code>-M iPhone-4</code>)</span>
  <span><strong>SoC header:</strong> <code>qemu-ios/include/hw/arm/s5l8930.h</code></span>
</div>

The iPhone 4 (GSM, `iPhone3,1`, board `N90AP`) uses Apple's **S5L8930** ("A4") SoC: a single-core **ARM Cortex-A8** (ARMv7-A, VFPv3 + NEON) paired with 512 MiB DRAM, a PowerVR SGX535 GPU, and a 640×960 portrait IPS panel.

## Confirmed `a4_n90` parameters (`ipad1.c:285–325`)

| Property | Value in `qemu-ios` | Notes |
|---|---|---|
| CPU | `cortex-a8` (1 core, `has_el2=false`, `has_el3=false`) | Verified in boot log: `[410fc080]` |
| DRAM | `0x20000000` (512 MiB) @ `0x40000000` | Matches physical iPhone 4 GSM |
| Clocks | APLL 800 MHz (`0xA0018641`), MPLL 500 MHz (`0xA000C3EA`) | Timer runs on fixed 24 MHz `osc24M` |
| Panel | `640 × 960`, 4 DSI lanes, `fb-base 0x4F700000` | Portrait; `stride = 2560`, `a8r8g8b8` |
| Battery / Wi-Fi | `1420 mAh` (`bq27540`), BCM4329 B1 (`P=N90 V=u`) | Modeled for iOS; not wired to Linux DT |
| UART mapping | `ttySAC0` console, `bt_uart = 3`, `gauge_uart = 5` | `exynos4210_uart` model |

## What qemu-ios models vs what Linux currently uses

`qemu-ios` actually models *more* S5L8930 silicon than our Linux kernel currently talks to — because upstream `qemu-ios` was built to boot iOS (XNU/Darwin), which uses completely different drivers and device-tree bindings than mainline Linux:

- **Wired & verified in Linux:** Cortex-A8, 4× PL192 VICs, PMGR Event Timer0 (`0xBF102000`, IRQ `0x06`), UART0 (`0x82500000`, IRQ `0x16`), and the framebuffer region at `0x4F700000` (via `simpledrm`).
- **Modeled in `qemu-ios`, not in Linux DT yet:** GPIO, I2C, SPI/multitouch, PMU (D1815), H2FMI NAND + IOP, SDIO, USB OTG/EHCI/OHCI, audio codec (CS42L61), sensors (AK8975B, LIS302DL, L3G4200D), display pipe/CLCD/RGBOUT.
- **Not modeled natively for Linux:** PowerVR SGX535 3D GPU (no open-source accelerated driver in this kernel; userspace must software-render via `pixman` / `QT_QUICK_BACKEND=software`).

## Why we start minimal

Bringing up native NAND/IOP, display pipe, and SPI multitouch drivers in Linux all at once would hide early boot bugs inside half a dozen unrelated subsystems. Keeping the DTS minimal — VICs + timer + UART0 + transitional `virtio-mmio` + `simplefb` — gave us a deterministic Linux shell in 5.4 s and an Omarchy login prompt right after. Replacing the transitional pieces is tracked under [Issue #3](https://github.com/Rocketkid300/omarchy-a4-vm/issues/3) and [Issue #2](https://github.com/Rocketkid300/omarchy-a4-vm/issues/2).

For the exhaustive upstream comparison, see the preserved [S5L8930 Hardware Map research report](../research/iceman-s5l8930-hardware-map.md).
