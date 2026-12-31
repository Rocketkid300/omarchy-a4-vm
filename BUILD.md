# Build / Reproduce

This document describes how to reconstruct the A4 bring-up environment from this repo.

## Host dependencies (Arch names)

Required tools (see also `dependencies.lock`): `git python3 make ninja meson pkg-config dtc clang lld bc bison flex cpio gzip`.

Notes:
- On this host, `/usr/bin/flex` is the real flex binary; a wrapper may exist in `~/.local/bin`. Scripts set `PATH=/usr/bin:/bin` and `LEX=/usr/bin/flex`.
- QEMU build also needs normal system libs for the selected qemu-ios config; if configure fails, install missing dev packages reported by Meson.

## 1. Bootstrap pinned sources

```bash
./scripts/bootstrap.sh
```

What it does (safe to re-run):
- clones `qemu-ios` if missing; checks out pinned commit `caccc2bd009c066718695ef20ac83e3541c45fcb`
- applies `patches/qemu/ipad1-linux-loader.patch` only when needed
- clones `kernel/linux-apple-n90` if missing; checks out pinned commit `8e79d535d2068ae9b9475d2e6850a6edd67fad5b`
- copies `kernel/config/s5l8930-a4-build.config` to `kernel/build-linux-a4/.config`

## 2. Build qemu-ios (A4)

```bash
./scripts/build-qemu-a4.sh
# or manual:
cd build-qemu-ios
# if first configure: see script; it uses --disable-download and local keycodemapdb/berkeley-softfloat-3/testfloat-3
ninja -j2 -C . qemu-system-arm
```

Expected binary: `build-qemu-ios/qemu-system-arm`

If the built binary was linked against `libsndio.so.7` (older host) and the host
only provides `libsndio.so.9`, `scripts/run-a4-rootfs.sh` auto-creates a
repo-local compat symlink under `build-qemu-ios/libcompat/` (gitignored).

## 3. Build kernel (A4)

```bash
./scripts/build-kernel-a4.sh
```

Expected outputs:
- `kernel/build-linux-a4/arch/arm/boot/zImage`
- `kernel/build-linux-a4/arch/arm/boot/Image`
- `kernel/build-linux-a4/arch/arm/boot/dts/apple/s5l8930-*.dtb` (upstream dtbs) / we use our custom DTS

## 4. Build/prepare DTB

```bash
dtc -I dts -O dtb \
  -o kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb \
  kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts
```

## 5. Build initramfs (A4 smoke)

Requires a static busybox binary at `kernel/initramfs-tools/bb/bin/busybox.static`
(gitignored; not built by bootstrap). The scripts exit with a clear error if missing.

```bash
./scripts/build-initramfs-a4.sh
```

## 6. Boot tests

A4 initramfs shell:
```bash
./scripts/run-a4.sh --serial logs/a4-serial-manual.log
```

A4 Omarchy rootfs (requires local A4 disk image, gitignored):
```bash
A4_DISK=disks/omarchy-a4-root-a4.raw ./scripts/run-a4-rootfs.sh --serial logs/a4-omarchy-manual.log
```

## Verification checklist

- `git apply --check patches/qemu/ipad1-linux-loader.patch` passes on pinned qemu-ios commit.
- `bash -n scripts/*.sh` passes.
- `dtc` compiles `kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts`.
- A4 serial log shows `console [ttySAC0] enabled` and shell/login evidence.

## Known build caveats

- `build-qemu-ios` may need pre-created subprojects (`keycodemapdb`, berkeley-softfloat-3, berkeley-testfloat-3) when `--disable-download` is used.
- Full QEMU/kernel builds are heavy; use `-j2`.
- Disk images are not in git; rootfs boot requires local image.
