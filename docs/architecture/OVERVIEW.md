# Architecture Overview

## Two paths

### A4 path (project goal)
QEMU (`qemu-ios`, `-M iPhone-4`) -> custom Linux loader in `hw/arm/ipad1.c` -> ARM zImage + DTB + initrd -> Linux on Apple A4/S5L8930 model -> Omarchy ARM userspace.

### Generic fallback path (control only)
`scripts/run-vm.sh` uses stock `qemu-system-aarch64 -M virt` with an aarch64 kernel and virtio devices. This is useful for userspace debugging but **does not count** as A4 emulation.

## Transitional A4 bring-up devices
To reach Linux/userspace quickly, the A4 DTB/QEMU patch currently exposes:
- `simple-framebuffer` at `0x4f700000` (640x960x32)
- `virtio-mmio` block at `0xBF500000` (IRQ 0x30) for root disk

These are bring-up aids; native iPhone 4 peripherals remain planned/incomplete.
