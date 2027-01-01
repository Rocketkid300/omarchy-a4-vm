# Milestone History

## Verified

- **M6 — A4 QEMU machine + Linux loader:** `qemu-ios` `-M iPhone-4` loads zImage/DTB/initrd via `patches/qemu/ipad1-linux-loader.patch`; three modern virtio-mmio transports (block/keyboard/mouse) and simplefb/simpledrm bring-up. Evidence: `patches/qemu/ipad1-linux-loader.patch`, `logs/a4-serial-1.log`, `logs/a4-input-devices-probe.log`.
- **M7 — A4 Linux shell:** Linux 6.17.0-rc1+ boots to BusyBox `~ #` on `ttySAC0`. Evidence: `logs/a4-serial-1.log`.
- **M8 — Omarchy A desktop on A4:** rootfs reaches multi-user/graphical target; Quickshell lock screen renders; PIN unlock reaches 640×960 desktop; foot terminal runs. Evidence: `logs/a4-omarchy-3.log`, `logs/a4-omarchy-graphical-3.log`, `logs/a4-omarchy-graphical-8.log`, `logs/a4-omarchy-graphical-8-journal.txt`, `docs/screenshots/a4-{lock-screen,lock-pin-filled,desktop,terminal-uname,terminal-proof,shutdown-labwc-log}.png`.
- **M9 — Input + on-disk persistence proof:** virtio keyboard/mouse enumerated as guest evdev devices; QMP key/pointer events observed. Proof file written in guest, clean shutdown completed, file confirmed host-side via read-only `debugfs`. Fresh second-boot persistence verified (boot-9 clean reboot, boot-10 in-guest read-only proof). Evidence: `logs/a4-input-devices-probe.log`, `logs/a4-input-events-probe.log`, `logs/a4-omarchy-graphical-8.log`, `logs/a4-m9-persist-boot9-20261231-112549.log`, `logs/a4-m9-persist-boot10-proof-20261231-112549.log`.

## Partial

- **M10 boot-marker A/B:** controlled 3x3 A/B completed on real `-M iPhone-4` (2027-01-01). Network-service masks reduced median graphical/login by 19.8s/44.4s (n=3/config, no overlap). No trial recorded clean guest shutdown (240s timeout → QMP quit); wall-clock polluted. Evidence: `benchmarks/a4-ab-20270101-010606/`.
- **M11 reproducible delivery:** pinned deps/bootstrap/patch/manifest/tests/CI exist; fresh-clone end-to-end boot not yet recorded.

## Current blocker

- **Clean guest shutdown on A4:** qemu-ios ipad1 has no QMP `system_powerdown` wiring; serial login/poweroff harness is unreliable; ctrl-alt-del caused hard reboot in a probe. Needed before M10 can be claimed end-to-end.

## Not achieved

- Native S5L8930 display/NAND/USB/touch drivers (transitional virtio-mmio/simplefb still used).
- Network inside A4 guest.
- Clean-shutdown M10 benchmark (boot markers measured; shutdown proof pending).
- Fresh-clone E2E release (M11).
- Physical N90AP bring-up (blocked: broken Home/Power buttons; no Apple USB device enumerated on this host; RAM-only m1n1→kernel→serial-shell goal not started).
