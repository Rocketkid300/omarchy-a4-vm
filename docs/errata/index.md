# Errata — MMIO & IRQ collisions

<div class="a4-meta-bar">
  <span><strong>Verified:</strong> 2026-12-30 against <code>qemu-ios</code> @ <code>caccc2bd</code></span>
  <span><strong>Sources:</strong> <code>hw/arm/ipad1.c</code> · <code>include/hw/arm/s5l8930.h</code></span>
</div>

Every entry below was checked against source. Nothing here is inferred.

## E1 — Transitional `virtio-mmio` overlaps `s->chipid` at `0xBF500000`

| Field | Value |
|---|---|
| **Address** | `0xBF500000` (32-bit, value `0xBF500000ULL`) |
| **Width** | 32-bit physical address; `hwaddr` is 64-bit on 64-bit hosts but this constant is 32-bit |
| **Collision** | `s->chipid` ROM (`0x1000` bytes via `S5L8930_CHIPID_BASE`) vs transitional `virtio-mmio` (`0x200` bytes) |
| **Source (chipid)** | `qemu-ios/include/hw/arm/s5l8930.h:55` → `#define S5L8930_CHIPID_BASE 0xbf500000`; `hw/arm/ipad1.c:1578` |
| **Source (virtio)** | `hw/arm/ipad1.c:2110` → `hwaddr vbase = 0xBF500000ULL;` |
| **Current impact** | Linux does not query CHIPID during this bring-up, so `virtio_blk` still enumerates `/dev/vda`. Memory region overlap is real. |
| **Status** | **Resolved (M6 hardening)** — transitional `virtio-mmio` moved to `0x90000000` (free hole above DART2 window; `ipad1.c` loader block) and DTB node updated to `virtio_blk_mmio@90000000`. CHIPID at `0xBF500000` is no longer overlapped. |

!!! note "About `0x8bf506000`"
    Some notes cite `0x8bf506000` (36 bits). Verified in source: the actual constant is
    `0xBF500000` (`ipad1.c:2110`, `s5l8930.h:55`). `0x8bf506000` is a transcription error and is
    not a valid 32-bit physical address. No 64-bit mapping exists in this machine.

## E2 — `virtio-mmio` shares IRQ `0x30` with `s5l8920.vxd`

| Field | Value |
|---|---|
| **IRQ** | `0x30` (global hardwired IRQ line to the PL192 VIC chain) |
| **Collision** | `s5l8920.vxd` at `0x85000000` uses `ipad1_irq(s, 0x30)` (`ipad1.c:1986-1987`); transitional `virtio-mmio` also passes `virq = 0x30` (`ipad1.c:2111`) |
| **Mapping** | `ipad1_irq(s, irq)` routes `irq / 32` to VIC n and `irq % 32` as the line; `0x30` = VIC1 line `0x10` |
| **Current impact** | VXD (H.264 decoder) is not in our minimal DTB and Linux does not use it; the shared line works for virtio during bring-up but is ambiguous if VXD is later enabled. |
| **Status** | **Resolved (M6 hardening)** — transitional `virtio-mmio` now uses IRQ `0x7f` (VIC3 line 31, unused by the S5L8930 model); VXD keeps `0x30`. |

## Verified state summary

| Item | Value |
|---|---|
| DRAM base / size | `0x40000000` / `0x20000000` (512 MiB) |
| zImage / DTB load | `0x42000000` / `0x48000000` |
| simplefb | `0x4F700000`, `0x258000`, 640×960 `a8r8g8b8` |
| transitional virtio-mmio | `0x90000000`, `0x200`, IRQ `0x7f` (VIC3:31) |
| UART0 | `0x82500000`, IRQ `0x16` (Linux `38`) |
| VIC chain | `0xBF200000` + `n*0x10000` (n = 0..3) |
| Timer0 | `0xBF102000`, IRQ `0x06` |
| VXD | `0x85000000`, IRQ `0x30` |

See [Memory Map](../hardware/MEMORY_MAP.md) and [Interrupts & UART](../hardware/INTERRUPTS_AND_UART.md).
