# Device Tree (A4 bring-up)

## Source
- `kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts`
- Compiled DTB: `kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb`

## Purpose
Minimal DT for qemu-ios A4 Linux boot and userspace bring-up:
- memory node (512MB @ 0x40000000)
- chosen/bootargs/stdout-path
- UART0
- VICs and timer
- simplefb framebuffer
- virtio-mmio node for transitional root disk

## Compile
```bash
dtc -I dts -O dtb -o kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts
```
