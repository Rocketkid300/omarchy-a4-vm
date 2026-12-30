# Changelog

## [Unreleased]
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
