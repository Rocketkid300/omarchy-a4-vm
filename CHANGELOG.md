# Changelog

## [Unreleased]
- M10 clean-shutdown proof on genuine `-M iPhone-4` (2027-01-01): fixed guest-side shutdown path by adding `a4.autopoweroff=1` initramfs cmdline flag (`scripts/build-initramfs-a4-rootfs.sh`) that installs a transient `/run` systemd unit to power off after `graphical.target` is active (no disk modification). Harness (`scripts/bench-a4-boot-run.py`) updated for autopoweroff mode and no longer counts reboot as clean. Evidence: `logs/a4-m10-autopoweroff-20270101-102341.log`, `logs/a4-m10-autopoweroff-h1-20270101-103535.log`, `benchmarks/a4-m10-autopoweroff-h1-20270101-103535.json` (`shutdown_clean_markers: True`, filesystems detached, "System halted instead"). Original 3x3 A/B boot-marker report remains valid; clean-shutdown A/B rerun deferred (host pressure).
- M9 verified on genuine `-M iPhone-4`: modern virtio-mmio keyboard/mouse (`force-legacy=false`) enumerated as guest evdev devices; QMP key/pointer events observed; Quickshell lock screen rendered, PIN unlock reached 640×960 desktop, foot terminal ran `uname -r`/proof file, clean `systemctl poweroff` (A4 halt). Evidence: `logs/a4-omarchy-graphical-8.log`, `logs/a4-omarchy-graphical-8-journal.txt`, `logs/a4-input-{devices,events}-probe.log`, `docs/screenshots/a4-*.png`.
- Regenerated `patches/qemu/ipad1-linux-loader.patch` from the actual qemu-ios source to include modern virtio-mmio (`force-legacy=false`) for all three transports.
- Docs/site sync: README/CURRENT_STATE/ROADMAP/TODO/gallery/milestones/errata/hardware/QEMU/kernel docs updated to match verified M8/M9 state; homepage milestone cards updated (hero identity unchanged).
- Repo professionalization: docs structure, CI, issue/PR templates, Dependabot, bootstrap/dependency lock, privacy audit notes.
- A4 graphical boot experiment: reached `Graphical Interface` target on `-M iPhone-4` with service masks; login prompt on ttySAC0 (no desktop proof).

## [milestone-a4-omarchy-multiuser] - 2026-12-30
- Booted Omarchy ARM rootfs on `-M iPhone-4` to `Welcome to Omarchy!` / `Reached target Multi-User System` / `omarchy-a login:` (serial evidence: `logs/a4-omarchy-3.log`).
- A4 rootfs boot uses a separate A4 disk copy (`disks/omarchy-a4-root-a4.raw`) to avoid damaging generic virt fallback disk.

## [milestone-a4-linux-shell] - 2026-12-30
- Built qemu-ios A4 Linux loader patch and booted Linux 6.17.0-rc1+ (`apple-n90`) on `-M iPhone-4` to BusyBox initramfs shell (`~ #`) over `ttySAC0` (evidence: `logs/a4-serial-1.log`).

## [milestone-a4-qemu-machine] - 2026-12-30
- Added `-M iPhone-4` Linux boot path in qemu-ios (`hw/arm/ipad1.c`) with DTB/initrd loading and transitional virtio-mmio/simplefb bring-up; patch captured in repo.

## [milestone-generic-omarchy-vm] - 2026-12-30 (legacy/pre-A4)
- Generic ARM `virt` Omarchy VM work existed before A4 bring-up (logs/screenshots retained). Not the final A4 objective.
