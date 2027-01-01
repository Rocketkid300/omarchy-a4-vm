# Milestone History

## Verified

- **M6 — A4 QEMU machine + Linux loader:** `qemu-ios` `-M iPhone-4` loads zImage/DTB/initrd via `patches/qemu/ipad1-linux-loader.patch`; three modern virtio-mmio transports (block/keyboard/mouse) and simplefb/simpledrm bring-up. Evidence: `patches/qemu/ipad1-linux-loader.patch`, `logs/a4-serial-1.log`, `logs/a4-input-devices-probe.log`.
- **M7 — A4 Linux shell:** Linux 6.17.0-rc1+ boots to BusyBox `~ #` on `ttySAC0`. Evidence: `logs/a4-serial-1.log`.
- **M8 — Omarchy A graphical target on A4:** rootfs reaches multi-user/graphical target; Quickshell lock screen/desktop/foot terminal observed in framebuffer/log evidence. Evidence: `logs/a4-omarchy-3.log`, `logs/a4-omarchy-graphical-3.log`, `logs/a4-omarchy-graphical-8.log`, `logs/a4-omarchy-graphical-8-journal.txt`, `docs/screenshots/a4-{lock-screen,lock-pin-filled,desktop,terminal-uname,terminal-proof,shutdown-labwc-log}.png`. Fully interactive desktop/hardware input not claimed as proven.
- **M9 — Persistence verification (complete, local proof):** proof file written in guest, clean shutdown completed, file confirmed host-side via read-only `debugfs`; fresh second boot read-back confirmed after controlled reboot (boot-9 clean reboot, boot-10 in-guest read-only proof). Transitional virtio keyboard/mouse probe events observed (`logs/a4-input-devices-probe.log`, `logs/a4-input-events-probe.log`), but fully interactive desktop/hardware input is not claimed as proven. Evidence: `logs/a4-omarchy-graphical-8.log`, `logs/a4-m9-persist-boot9-20261231-112549.log`, `logs/a4-m9-persist-boot10-proof-20261231-112549.log`.
- **M10 — Performance/clean-shutdown (complete, local proof):** controlled 3x3 A/B boot-marker measurement on real `-M iPhone-4` (`benchmarks/a4-ab-20270101-010606/`): network-service masks reduced median graphical/login by 19.8s/44.4s (n=3/config, no overlap). Original 6 A/B trials did not record clean guest shutdown (240s timeout → QMP quit; wall-clock polluted). Clean shutdown proven separately via `a4.autopoweroff=1` transient /run systemd unit (`scripts/build-initramfs-a4-rootfs.sh`): `logs/a4-m10-autopoweroff-20270101-102341.log`, `logs/a4-m10-autopoweroff-h1-20270101-103535.log`, `benchmarks/a4-m10-autopoweroff-h1-20270101-103535.json` (`shutdown_clean_markers: True`, filesystems detached, "System halted instead"). 3x3 A/B rerun with clean-shutdown mode is deferred supplementary benchmarking (non-blocking).

## Partial

- **M11 reproducible delivery:** pinned deps/bootstrap/patch/manifest/tests/CI exist; fresh-clone end-to-end build+boot not yet recorded (blocked until host I/O is sustainably healthy, then run proof).

## Current blocker

- **M11 fresh-clone proof (deferred):** host I/O pressure must be consistently low before clone/build/boot verification. No QEMU/build launched.

## Not achieved

- Native S5L8930 display/NAND/USB/touch drivers (transitional virtio-mmio/simplefb still used).
- Network inside A4 guest.
- 3x3 A/B rerun with clean-shutdown mode (deferred supplementary benchmark; M10 already complete on local proof).
- Measured TCG boot/CPU/RAM/graphics benchmark report beyond existing boot-marker A/B (no invented numbers).
- Fresh-clone E2E release (M11).
- Physical N90AP bring-up (blocked: broken Home/Power buttons; no Apple USB device enumerated on this host; RAM-only m1n1→kernel→serial-shell goal not started).
