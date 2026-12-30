# Troubleshooting

Common failure modes seen during bring-up and how we solved them.

## `flex` wrapper hangs or spawns a GUI during kernel build
This host had a wrapper script named `flex` earlier in `PATH`. Override both `PATH` and `LEX` (already baked into `scripts/build-kernel-a4.sh`):

```bash
PATH=/usr/bin:/bin LEX=/usr/bin/flex make -C kernel/linux-apple-n90 ARCH=arm LLVM=1 O=kernel/build-linux-a4 -j2 zImage
```

## QEMU starts, serial log stays empty
- Confirm `-dtb` points to `kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb` (rebased to `0x40000000`, **not** upstream `0x00000000`).
- Confirm `-append` contains `earlycon=s5l,0x82500000 console=ttySAC0,115200`.
- Remember `uart: failed to enable baudclk` is harmless — silence only before `earlycon` indicates a bad DTB or kernel load address.

## Systemd hangs for minutes on `ttySAC0` or D-Bus
- `A start job is running for /dev/ttySAC0` and 1–2 min `dbus-daemon` waits happen under single-core TCG with udev coldplug active. Tracked in [Issue #5](https://github.com/Rocketkid300/omarchy-a4-vm/issues/5).
- Pass extra `systemd.mask=` entries via `--append` when isolating a single service (see `scripts/run-a4-rootfs.sh`).

## `qemu-ios` link fails with undefined OpenSSL / EVP symbols
Check that `patches/qemu/ipad1-linux-loader.patch` applied cleanly — its `hw/arm/meson.build` hunk links `libcrypto` unconditionally on Linux (not just Windows).

## Patch fails `git apply --check`
Verify `qemu-ios` is on the exact pinned commit from `dependencies.lock`:

```bash
git -C qemu-ios rev-parse HEAD
# expected: caccc2bd009c066718695ef20ac83e3541c45fcb
git -C qemu-ios apply --check ../patches/qemu/ipad1-linux-loader.patch
```

## Headless QEMU — where is the window?
`scripts/build-qemu-a4.sh` currently compiles with `--disable-sdl --disable-gtk --disable-vnc --disable-opengl`. Reconfigure with a display backend before trying to visually inspect M8/M9 frames.
