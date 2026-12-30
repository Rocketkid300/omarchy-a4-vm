# Project Overview

## Goal
Build a genuine **Apple A4 / S5L8930 (iPhone 4, N90)** QEMU emulation path that boots Linux and runs an interactive Omarchy desktop at **640x960 (portrait)**.

## What exists today (verified)
- A4 Linux boot to BusyBox shell on `-M iPhone-4` (`logs/a4-serial-1.log`).
- Omarchy rootfs boots to multi-user/login on `-M iPhone-4` (`logs/a4-omarchy-3.log`).
- Graphical target reached in one masked boot (`logs/a4-omarchy-graphical-3.log`) but no desktop UI proof.

## What does not exist yet
- Proven interactive A4 desktop session (greetd/labwc/quickshell visible and controllable).
- A4-native input/storage/network/display controller integration.
- Reproducible end-to-end release.

## Components
- **QEMU:** qemu-ios fork + local Linux loader patch (`patches/qemu/ipad1-linux-loader.patch`).
- **Kernel:** archeYR Linux `apple-n90` (pinned commit), custom minimal DTS for qemu-ios bring-up.
- **Userspace:** Omarchy ARM rootfs image (local, gitignored), booted via transitional virtio-mmio block + simplefb.
