# 01 · What We Are Actually Building

<div class="a4-meta-bar">
  <span><strong>Reading time:</strong> 4 min</span>
  <span><strong>Status:</strong> <span class="a4-st a4-st--ok">Read</span></span>
  <span><strong>Next:</strong> <a href="../02-build-qemu-and-kernel/">02 · Build QEMU &amp; Kernel</a></span>
</div>

The goal of A4 LAB is to boot **real Linux (`6.17.0-rc1+`, `apple-n90`)** and the **unmodified Omarchy A (`armv7h`) userspace** on an emulated **Apple A4 / S5L8930** (iPhone 4 GSM, `N90AP`) — inside a desktop window at 640×960 portrait.

That sounds simple until you hit three hard constraints right away:

1. **Upstream QEMU `-M virt` refuses `-cpu cortex-a8`.** It only accepts `cortex-a7`, `cortex-a15`, `max`, and `max-v8`. Calling a `cortex-a7` VM "an iPhone 4 emulator" would be dishonest.
2. **OrchardLinux's Omarchy A only supports A5–A13 devices.** Its published ARMv7 kernels lack both `CONFIG_ARCH_S5L8930` and `CONFIG_ARCH_VIRT`.
3. **`blake-lucas/qemu-ios` emulates S5L8930 well enough to boot iOS — not Linux.** It rejects `-kernel/-dtb/-initrd` and expects Apple's `K48KBOOT` format and register convention.

## Our two-track strategy

Instead of debugging QEMU, the kernel, and Wayland userspace all at the same time, we split the workspace cleanly:

- **Control VM (`-M virt`, `scripts/run-vm.sh`):** runs the published Omarchy A rootfs on upstream QEMU 11.2.0 (`-cpu cortex-a7`, Alpine `linux-virt 7.3.11`). This proved the userspace itself works at 640×960 portrait (PIN unlock, Labwc, Quickshell) and gave us reference screenshots.
- **A4 target (`-M iPhone-4`, `scripts/run-a4*.sh`):** runs `archeYR/linux` on patched `qemu-ios` (11.0.5) using genuine Cortex-A8, 4× PL192 VICs, PMGR timer, and UART0 — plus two clearly labeled transitional bridges (`virtio-mmio` for disk, `simplefb` for scanout) until native Linux drivers exist.

<div class="a4-diagram-plate">
  <img src="../../assets/diagrams/system-architecture.svg" alt="A4 target path vs generic ARM virt control VM" />
</div>

## What is already proven vs still open

- **Proven:** `-M iPhone-4` boots `Linux 6.17.0-rc1+` to a BusyBox shell on `ttySAC0` (`logs/a4-serial-1.log`), mounts the Omarchy A ext4 image over `/dev/vda`, and reaches both `multi-user.target` (`logs/a4-omarchy-3.log`) and `graphical.target` (`logs/a4-omarchy-graphical-3.log`).
- **Still open:** capturing an actual rendered desktop frame on `-M iPhone-4`, exposing input devices (`/sys/class/input` is empty), and retiring the `0xBF500000` / IRQ `0x30` transitional collisions.

Next: [02 · Build QEMU & the A4 Kernel](02-build-qemu-and-kernel.md).
