# Project Overview

## Goal
Build a genuine **Apple A4 / S5L8930 (iPhone 4, N90)** QEMU emulation path that boots Linux and runs an interactive Omarchy desktop at **640x960 (portrait)**.

## What exists today (verified on `-M iPhone-4`)

- **M7:** Linux 6.17.0-rc1+ boots to BusyBox shell on `ttySAC0` (`logs/a4-serial-1.log`).
- **M8:** Omarchy A ARMv7 rootfs reaches graphical target on `-M iPhone-4`; Quickshell lock screen/desktop/foot terminal observed in framebuffer/log evidence (`logs/a4-omarchy-graphical-8.log`). Fully interactive desktop/hardware input is not claimed as proven.
- **M9 (input probes):** transitional virtio keyboard/mouse enumerated as guest evdev devices; QMP key/pointer events observed in probes (`logs/a4-input-{devices,events}-probe.log`). Not claimed as proven fully interactive desktop/hardware input.
- **M9 (persistence):** a file written in the guest survived clean shutdown and is confirmed host-side via read-only `debugfs`; persistence verified across a fresh second A4 boot (`logs/a4-m9-persist-boot9-20261231-112549.log`, `logs/a4-m9-persist-boot10-proof-20261231-112549.log`).
- **M10 (complete, local proof):** controlled 3x3 A/B boot-marker measurement on real `-M iPhone-4` (`benchmarks/a4-ab-20270101-010606/`, network-service masks reduced median graphical/login by 19.8s/44.4s, n=3/config, no overlap; original 6 trials had no clean shutdown). Clean shutdown proven separately via `a4.autopoweroff=1` (`logs/a4-m10-autopoweroff-20270101-102341.log`, `logs/a4-m10-autopoweroff-h1-20270101-103535.log`, `benchmarks/a4-m10-autopoweroff-h1-20270101-103535.json`). 3x3 A/B rerun with clean-shutdown mode is deferred supplementary benchmarking (non-blocking).

## What does not exist yet

- Native S5L8930 display/NAND/USB/touch drivers (A4 path currently uses transitional `simpledrm`/simplefb + virtio-mmio).
- Network inside the A4 guest.
- 3x3 A/B rerun with clean-shutdown mode (deferred supplementary benchmark; M10 clean-shutdown proof already exists).
- Measured TCG boot/CPU/RAM/graphics benchmark report beyond the existing boot-marker A/B (no invented numbers).
- Reproducible end-to-end fresh-clone release flow (M11, partial/blocked).

## Components

- **QEMU:** `blake-lucas/qemu-ios` (pinned `caccc2bd`) + local Linux loader patch (`patches/qemu/ipad1-linux-loader.patch`).
- **Kernel:** `archeYR/linux` `apple-n90` (pinned `8e79d535`), custom minimal DTS for qemu-ios bring-up (`kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts`).
- **Userspace:** official Omarchy A ARMv7 rootfs image (local, gitignored), booted from `disks/omarchy-a4-root-a4.raw` via transitional virtio-mmio block + simplefb/simpledrm.

## Safety

- Never touch the physical iPhone.
- Never modify `disks/omarchy-a4-root.raw` or `disks/backups/`.
- Keep the generic `-M virt` control path (`scripts/run-vm.sh`) separate from the A4 path.
