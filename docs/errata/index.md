# Errata — MMIO & IRQ collisions

<div class="a4-meta-bar">
  <span><strong>Verified:</strong> 2026-12-31 against <code>qemu-ios</code> @ <code>caccc2bd</code> + local patch</span>
  <span><strong>Sources:</strong> <code>hw/arm/ipad1.c</code> · <code>include/hw/arm/s5l8930.h</code> · <code>patches/qemu/ipad1-linux-loader.patch</code></span>
</div>

Every entry below was checked against source. Nothing here is inferred.

## E1 — Transitional `virtio-mmio` overlapped `s->chipid` at `0xBF500000` (resolved)

| Field | Value |
|---|---|
| **Address** | `0xBF500000` (`S5L8930_CHIPID_BASE`) |
| **Collision** | `s->chipid` ROM (`0x1000` bytes) vs an early transitional `virtio-mmio` mapping (`0x200` bytes) |
| **Source (chipid)** | `qemu-ios/include/hw/arm/s5l8930.h:55` → `#define S5L8930_CHIPID_BASE 0xbf500000`; `hw/arm/ipad1.c:1578` |
| **Current state** | Transitional virtio-mmio block transport lives at `0x90000000` (IRQ `0x7f`, VIC3:31); CHIPID is no longer overlapped. |
| **Status** | **Resolved (M6 hardening).** |

!!! note "About `0x8bf506000`"
    Some notes cite `0x8bf506000` (36 bits). Verified in source: the actual constant is
    `0xBF500000` (`s5l8930.h:55`, `ipad1.c:1578`). `0x8bf506000` is a transcription error and is
    not a valid 32-bit physical address.

## E2 — `virtio-mmio` shared IRQ `0x30` with `s5l8920.vxd` (resolved)

| Field | Value |
|---|---|
| **IRQ** | `0x30` (global line; `ipad1_irq` routes to VIC1 line `0x10`) |
| **Collision** | `s5l8920.vxd` at `0x85000000` uses `ipad1_irq(s, 0x30)`; an early transitional `virtio-mmio` transport also used `0x30`. |
| **Current state** | VXD keeps IRQ `0x30`. Transitional virtio-mmio uses VIC3 lines 31–29: block `0x7f`, keyboard `0x7e`, mouse `0x7d`. |
| **Status** | **Resolved (M6 hardening).** |

## Verified state summary

| Item | Value |
|---|---|
| DRAM base / size | `0x40000000` / `0x20000000` (512 MiB) |
| zImage / DTB load | `0x42000000` / `0x48000000` |
| simplefb | `0x4F700000`, `0x258000`, 640×960 `a8r8g8b8` |
| virtio-mmio block | `0x90000000`, `0x200`, IRQ `0x7f` (VIC3:31), modern (`force-legacy=false`) |
| virtio-mmio keyboard | `0x90001000`, `0x200`, IRQ `0x7e` (VIC3:30), modern |
| virtio-mmio mouse | `0x90002000`, `0x200`, IRQ `0x7d` (VIC3:29), modern |
| UART0 | `0x82500000`, IRQ `0x16` (Linux `38`) |
| VIC chain | `0xBF200000` + `n*0x10000` (n = 0..3) |
| Timer0 | `0xBF102000`, IRQ `0x06` |
| VXD | `0x85000000`, IRQ `0x30` |

See [Memory Map](../hardware/MEMORY_MAP.md) and [Interrupts & UART](../hardware/INTERRUPTS_AND_UART.md).
