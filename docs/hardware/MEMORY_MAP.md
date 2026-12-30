# Memory Map (A4 bring-up)

Sources: `qemu-ios/hw/arm/ipad1.c`, `kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts`.

## RAM / load addresses
| Item | Address | Notes |
|---|---:|---|
| DRAM base | `0x40000000` | 512MB (`0x20000000`) |
| zImage load | `0x42000000` | DRAM + 32MB |
| DTB load | `0x48000000` | DRAM + 128MB |
| initrd | top of RAM (aligned down 4K) | set by loader in DTB |

## Devices (current DTS / bring-up)
| Device | Base | IRQ / notes |
|---|---:|---|
| UART0 (Samsung UART / s5l) | `0x82500000` | IRQ 0x16 (per DTS) |
| VIC(s) | `0xBF200000`..`0xBF203000` | PL192 x4 in DTS |
| Timer1 (s5l8930-timer) | `0xBF102000` | IRQ 6 |
| simplefb framebuffer | `0x4F700000` | 640x960x32, stride 2560 |
| virtio-mmio (transitional block) | `0xBF500000` | IRQ 0x30 |

## Caveats
- This is a qemu-ios/Linux bring-up map, not a complete iPhone 4 hardware map.
- Transitional virtio-mmio/simplefb are not native A4 peripherals.
