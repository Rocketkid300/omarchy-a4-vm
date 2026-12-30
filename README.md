# omarchy-a4-vm

Private WIP project: booting **Omarchy (ARMv7) on a genuine Apple A4/S5L8930 (iPhone 4) QEMU machine** (`qemu-ios` `-M iPhone-4`).

## Status (2026-12-30)
- **M7 proven:** Linux 6.17.0-rc1+ (archeYR `apple-n90`) boots to a BusyBox initramfs shell on `-M iPhone-4` (UART `ttySAC0`). Evidence: `logs/a4-serial-1.log`.
- **M8 partial:** Omarchy rootfs reaches `Welcome to Omarchy!` / `Reached target Multi-User System` / `omarchy-a login:` on A4. Evidence: `logs/a4-omarchy-3.log`.
- **Not done:** interactive 640x960 Omarchy desktop on A4, A4-native storage/input/network, reproducible delivery.

## What's here
- `patches/` — qemu-ios A4 Linux loader patch (`ipad1.c` + meson fix).
- `scripts/` — build/run scripts for A4 kernel/QEMU/initramfs/VM.
- `kernel/dts/`, `kernel/config/` — A4 DTB source + kernel config.
- `docs/` — research, plan, progress notes, screenshots.
- `logs/` — serial/boot evidence.
- `PROGRESS.md`, `TODO.md`, `DECISIONS.md`.

## What is NOT in git
Large disk images, upstream source checkouts (`qemu-ios/`, `kernel/linux-apple-n90/`), build dirs, downloads, and secrets are intentionally gitignored. Rebuild from source + patch.

## Rebuild (high level)
1. Clone `blake-lucas/qemu-ios` (commit `caccc2bd...`) into `qemu-ios/` and apply `patches/qemu-ios-ipad1-linux-loader.patch`.
2. Configure/build qemu-system-arm (`build-qemu-ios/`, `-j2`).
3. Clone `archeYR/linux` branch `apple-n90` into `kernel/linux-apple-n90/` and build with `kernel/config/s5l8930-a4-build.config`.
4. Build DTB/initramfs with `scripts/`.
5. Boot with `scripts/run-a4.sh` / `scripts/run-a4-rootfs.sh`.

## Safety
- Never commit/publish disk images, backups, or secrets.
- Keep original/backup VM disks outside this repo.

Repository: https://github.com/Rocketkid300/omarchy-a4-vm
