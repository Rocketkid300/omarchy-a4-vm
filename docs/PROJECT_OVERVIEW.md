# Project Overview

## Goal
Build a genuine **Apple A4 / S5L8930 (iPhone 4, N90)** QEMU emulation path that boots Linux and runs an interactive Omarchy desktop at **640x960 (portrait)**.

## What exists today (verified on `-M iPhone-4`)

- **M7:** Linux 6.17.0-rc1+ boots to BusyBox shell on `ttySAC0` (`logs/a4-serial-1.log`).
- **M8:** Omarchy A ARMv7 rootfs reaches multi-user/graphical target, renders the Quickshell lock screen, accepts PIN `123456` (virtio keyboard via QMP), unlocks to the 640×960 desktop, and runs a foot terminal session (`logs/a4-omarchy-graphical-8.log`).
- **M9 (input):** virtio keyboard + virtio mouse are enumerated as guest evdev devices; QMP key/pointer events are observed in the guest (`logs/a4-input-{devices,events}-probe.log`).
- **M9 (persistence proof):** a file written in the guest survived clean shutdown and is confirmed on the image host-side via read-only `debugfs` (second fresh-boot check still pending).

## What does not exist yet

- Persistence verified across a fresh second A4 boot.
- Native S5L8930 display/NAND/USB/touch drivers (A4 path currently uses transitional `simpledrm`/simplefb + virtio-mmio).
- Network inside the A4 guest.
- Measured A4 performance benchmarks (M10).
- Reproducible end-to-end fresh-clone release flow (M11).

## Components

- **QEMU:** `blake-lucas/qemu-ios` (pinned `caccc2bd`) + local Linux loader patch (`patches/qemu/ipad1-linux-loader.patch`).
- **Kernel:** `archeYR/linux` `apple-n90` (pinned `8e79d535`), custom minimal DTS for qemu-ios bring-up (`kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts`).
- **Userspace:** official Omarchy A ARMv7 rootfs image (local, gitignored), booted from `disks/omarchy-a4-root-a4.raw` via transitional virtio-mmio block + simplefb/simpledrm.

## Safety

- Never touch the physical iPhone.
- Never modify `disks/omarchy-a4-root.raw` or `disks/backups/`.
- Keep the generic `-M virt` control path (`scripts/run-vm.sh`) separate from the A4 path.
