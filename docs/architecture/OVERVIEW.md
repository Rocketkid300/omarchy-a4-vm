# Architecture Overview

<div class="a4-meta-bar">
  <span><strong>Target:</strong> Apple A4 / S5L8930 (iPhone 4, N90AP)</span>
  <span><strong>Host control:</strong> QEMU 11.2.0 <code>-M virt</code></span>
</div>

The whole point of A4 LAB is to stop pretending a generic ARM `virt` machine is an iPhone 4. We keep two completely separate execution paths side by side — one to run the real S5L8930 emulation, and one solely as a known-good userspace control so we can tell a QEMU bug apart from an Omarchy bug.

<div class="a4-diagram-plate">
  <img src="../../assets/diagrams/system-architecture.svg" alt="System architecture diagram comparing the A4 target path with transitional bring-up aids and the generic ARM virt control VM" />
</div>

## Why two paths exist

Upstream QEMU's `-M virt` rejects `-cpu cortex-a8` outright (it only permits `cortex-a7`, `cortex-a15`, `max`, and `max-v8`). Meanwhile, OrchardLinux's Omarchy A supports A5–A13 devices — none of its kernels include `s5l8930` or `ARCH_VIRT`.

So we split the problem in two:

1. **Control VM (`-M virt`, `scripts/run-vm.sh`):** boots the published Omarchy A `armv7h` rootfs under Alpine `linux-virt 7.3.11-0-virt` with `virtio-gpu-pci` and `pixman`. This proved the real userspace works at 640×960 portrait (PIN unlock, Labwc, Quickshell) and gave us reference screenshots.
2. **A4 target (`-M iPhone-4`, `scripts/run-a4*.sh`):** uses `blake-lucas/qemu-ios` (QEMU 11.0.5) patched to accept a Linux `zImage`, DTB, and initramfs directly, running `archeYR/linux` (`apple-n90`, `6.17.0-rc1+`).

## Native silicon vs transitional scaffolding

Getting a real SoC model to boot modern Linux userspace is much easier if you keep the **CPU, interrupt controller, timers, and console faithful** from day one, and temporarily bridge storage and framebuffer until native drivers exist:

| Layer | Component | Classification | Source of truth |
|---|---|---|---|
| CPU | Cortex-A8 (single core, no EL2/EL3) | **Native S5L8930** | `ipad1.c` (`a4_n90`) |
| Interrupts | 4× ARM PL192 VICs, daisy-chained | **Native S5L8930** | `ipad1.c:1587–1602` |
| Timer | PMGR event timer 0 (24 MHz, IRQ `0x06`) | **Native S5L8930** | `s5l8930_pmgr.c` |
| Console | UART0 at `0x82500000` (IRQ `0x16` / Linux `38`) | **Native address** (`exynos4210_uart` model) | `ipad1.c:2079` |
| Block storage | `virtio-mmio` at `0x90000000` (`/dev/vda`) | **Transitional aid** (modern, `force-legacy=false`) | `ipad1.c`, DTS |
| Display scanout | `simple-framebuffer` / `simpledrm` at `0x4F700000` (640×960) | **Transitional DT binding** over QEMU FB | `ipad1.c:1669`, DTS |
| Input | virtio keyboard `0x90001000`, mouse `0x90002000` | **Transitional aid** (modern virtio-input) | `ipad1.c`, DTS, `logs/a4-input-*-probe.log` |

This distinction matters. Whenever a milestone claims "verified on A4," we mean verified on `-M iPhone-4` with the exact transitional aids listed above — never pretending `virtio-blk` is Apple NAND/H2FMI.

## Next chapters

- [Boot Flow & Handoff](BOOT_FLOW.md) — exact loader steps, CPU registers, and real timings.
- [Memory Map](../hardware/MEMORY_MAP.md) — DRAM layout, MMIO regions, and the `0xBF500000` overlap.
- [Interrupts & UART](../hardware/INTERRUPTS_AND_UART.md) — PL192 daisy-chain, IRQ `0x30` collision, and `ttySAC0`.
