# Memory Map (S5L8930 / `qemu-ios`)

<div class="a4-meta-bar">
  <span><strong>Sources:</strong> <code>s5l8930.h</code> · <code>ipad1.c</code> · <code>s5l8930-apple-n90.qemu-ios-min.dts</code></span>
  <span><strong>DRAM:</strong> 512 MiB @ <code>0x40000000</code></span>
</div>

Upstream `archeYR/linux` (`s5l8930-apple-n90.dts`) declares RAM starting at physical address `0x00000000` — because openiBoot/iBoot maps things differently from `qemu-ios`. `qemu-ios` puts S5L8930 DRAM at **`0x40000000`** (`S5L8930_DRAM_BASE`). Booting an unmodified upstream DTB fails immediately; rebasing `memory`, `framebuffer`, and `fbmem` by `+0x40000000` was one of the first real breakthroughs in M7.

<div class="a4-diagram-plate">
  <img src="../../assets/diagrams/memory-map.svg" alt="Physical address map for S5L8930 / qemu-ios including DRAM staging addresses, MMIO peripherals, and the 0xBF500000 overlap" />
</div>

## DRAM staging layout (`0x40000000 – 0x60000000`)

| Range / Base | Size | Purpose | Origin |
|---|---:|---|---|
| `0x40000000` | `0x20000000` (512 MiB) | Primary guest DRAM (`a4_n90.dram_size`) | `ipad1.c:286, 1499` |
| `0x40008000` | kernel `Image` (~24.8 MiB) | Decompressed kernel target (`AUTO_ZRELADDR`) | Linux ARM boot protocol |
| `0x42000000` | `zImage` (~9.6 MiB) | Compressed kernel load address (`PC` entry) | `ipad1.c:435` |
| `0x48000000` | DTB + `0x00200000` reserve | Flattened device tree (`r2`) | `ipad1.c:436–437` |
| `0x4F700000` | `0x00258000` (2.34 MiB) | `simplefb` / `fbmem` (`no-map`), 640×960 `a8r8g8b8`, stride 2560 | `ipad1.c:1669`, DTS |
| `top - size` | ~634 KiB (4 KiB aligned) | `initramfs` (`linux,initrd-{start,end}`) | `ipad1.c:780` |
| `0x60000000` | mirror alias | `dram_hi` (`DRAM_BASE + dram_size`); quirk for 512 MiB n90 | `ipad1.c:1507` |

!!! note "About `dram_hi`"
    `qemu-ios` comments describe `dram_hi` as "second window 256 MiB up" (`0x50000000`), which holds for 256 MiB boards (iPad 1 / iPod touch 4). On iPhone 4 (512 MiB), the formula lands at `0x60000000`. Linux ignores it as long as DT `memory` stays at `0x40000000` / `0x20000000`.

## MMIO peripheral map (`0x80000000 – 0xBFA01000`)

| Base | Size (DT / model) | Device | IRQ | Exposed to Linux DT? |
|---|---|---|---:|---|
| `0x80000000` | SDHCI | SDIO / Wi-Fi | `0x26` | No |
| `0x82500000` | `0x1000` DT (`256` regs) | UART0 (`ttySAC0`, `earlycon s5l`) | `0x16` (Linux `38`) | **Yes** |
| `0x84000000` | `0x00040000` (256 KiB) | On-die SRAM | — | No |
| `0x85000000` | model | `s5l8920.vxd` H.264 decoder | **`0x30`** | No |
| `0x86000000` | PHY / DWC OTG | USB PHY + OTG (`0x86100000`) | `0x0D` | No |
| `0xBF100000` | `0x8000` | PMGR (clocks, gates, power) | — | Indirect (timer window) |
| `0xBF102000` | `0x4000` DT | Event Timer0 (`osc24M`, 24 MHz) | `0x06` | **Yes** |
| `0xBF200000` | `0x1000` | **VIC0** (ARM PL192, hwirq `0x00–0x1F`) | → CPU IRQ/FIQ | **Yes** |
| `0xBF210000` | `0x1000` | **VIC1** (ARM PL192, hwirq `0x20–0x3F`) | → VIC0 daisy | **Yes** |
| `0xBF220000` | `0x1000` | **VIC2** (ARM PL192, hwirq `0x40–0x5F`) | → VIC1 daisy | **Yes** |
| `0xBF230000` | `0x1000` | **VIC3** (ARM PL192, hwirq `0x60–0x7F`) | → VIC2 daisy | **Yes** |
| `0xBF500000` | `0x1000` | CHIPID ROM (`s->chipid`) — no longer overlapped | — | Indirect |
| `0x90000000` | `0x200` | transitional `virtio-mmio` block (`/dev/vda`) | `0x7f` (VIC3:31) | Yes |
| `0x90001000` | `0x200` | transitional `virtio-mmio` keyboard | `0x7e` (VIC3:30) | Yes |
| `0x90002000` | `0x200` | transitional `virtio-mmio` mouse | `0x7d` (VIC3:29) | Yes |
| `0xBFA00000` | `0x1000` | GPIO interrupt controller | `0x74` | No |

Earlier notes listed the VIC range as `0xBF200000..0xBF203000` — that was wrong. Each PL192 occupies a full `0x10000` stride slot (`S5L8930_VIC_BASE(n) = 0xbf200000 + n * 0x10000`).

!!! note "Resolved overlap (M6 hardening)"
    `s->chipid` is mapped at `S5L8930_CHIPID_BASE` (`0xBF500000`, `ipad1.c:1578`). The transitional `virtio-mmio` block transport was moved to `0x90000000` with IRQ `0x7f` (VIC3 line 31), freeing both the CHIPID address and IRQ `0x30` (VXD). Keyboard/mouse transports were later added at `0x90001000`/`0x90002000` (IRQs `0x7e`/`0x7d`) with `force-legacy=false` (modern virtio-mmio, required by Linux `virtio_input`). See `docs/errata/index.md`.
