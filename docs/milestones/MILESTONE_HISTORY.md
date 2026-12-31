# Milestone History

## Verified

- **M6 — A4 QEMU machine + Linux loader:** `qemu-ios` `-M iPhone-4` loads zImage/DTB/initrd via `patches/qemu/ipad1-linux-loader.patch`; three modern virtio-mmio transports (block/keyboard/mouse) and simplefb/simpledrm bring-up. Evidence: `patches/qemu/ipad1-linux-loader.patch`, `logs/a4-serial-1.log`, `logs/a4-input-devices-probe.log`.
- **M7 — A4 Linux shell:** Linux 6.17.0-rc1+ boots to BusyBox `~ #` on `ttySAC0`. Evidence: `logs/a4-serial-1.log`.
- **M8 — Omarchy A desktop on A4:** rootfs reaches multi-user/graphical target; Quickshell lock screen renders; PIN unlock reaches 640×960 desktop; foot terminal runs. Evidence: `logs/a4-omarchy-3.log`, `logs/a4-omarchy-graphical-3.log`, `logs/a4-omarchy-graphical-8.log`, `logs/a4-omarchy-graphical-8-journal.txt`, `docs/screenshots/a4-{lock-screen,lock-pin-filled,desktop,terminal-uname,terminal-proof,shutdown-labwc-log}.png`.
- **M9 — Input + on-disk persistence proof:** virtio keyboard/mouse enumerated as guest evdev devices; QMP key/pointer events observed. Proof file written in guest, clean shutdown completed, file confirmed host-side via read-only `debugfs`. Evidence: `logs/a4-input-devices-probe.log`, `logs/a4-input-events-probe.log`, `logs/a4-omarchy-graphical-8.log`.

## Partial

- **M9 persistence across fresh boot:** same-image proof is verified; a second clean boot has not yet been observed reading the file back from the guest.
- **M11 reproducible delivery:** pinned deps/bootstrap/patch/manifest/tests/CI exist; fresh-clone end-to-end boot not yet recorded.

## Not achieved

- Native S5L8930 display/NAND/USB/touch drivers (transitional virtio-mmio/simplefb still used).
- Network inside A4 guest.
- Measured A4 performance benchmarks (M10).
- Fresh-clone E2E release (M11).
