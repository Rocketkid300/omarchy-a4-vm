# Reference Index

Quick jumps to exact specs and repository files (external links open on GitHub `main`):

## Hardware & QEMU
- [Memory Map](../hardware/MEMORY_MAP.md) — DRAM layout, MMIO regions, `0xBF500000` overlap
- [Interrupts & UART](../hardware/INTERRUPTS_AND_UART.md) — 4× PL192 VIC daisy-chain, IRQ `0x30`, `ttySAC0`
- [Apple A4 / S5L8930](../hardware/APPLE_A4.md) — `a4_n90` parameters
- [QEMU `iPhone-4` Machine](../qemu/IPHONE4_MACHINE.md) — `ipad1-linux-loader.patch` breakdown

## Kernel & Userspace
- [Kernel Build & Config](../kernel/KERNEL_BUILD.md) — verified `CONFIG_*` flags
- [Device Tree Reference](../kernel/DEVICE_TREE.md) — minimal DTS nodes
- [Omarchy A4 Port](../omarchy/OMARCHY_A4_PORT.md) — masks, boot delays, open UI gaps

## Canonical Repository Artifacts
- [`dependencies.lock`](https://github.com/Rocketkid300/omarchy-a4-vm/blob/main/dependencies.lock) — pinned commits and host tools
- [`patches/qemu/ipad1-linux-loader.patch`](https://github.com/Rocketkid300/omarchy-a4-vm/blob/main/patches/qemu/ipad1-linux-loader.patch) — complete 230-line `qemu-ios` diff
- [`kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts`](https://github.com/Rocketkid300/omarchy-a4-vm/blob/main/kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts) — minimal A4 DTS
- [`scripts/`](https://github.com/Rocketkid300/omarchy-a4-vm/tree/main/scripts) — bootstrap, build, boot, and `pre-push` hook scripts
- [`.github/workflows/ci.yml`](https://github.com/Rocketkid300/omarchy-a4-vm/blob/main/.github/workflows/ci.yml) — lightweight CI validation
