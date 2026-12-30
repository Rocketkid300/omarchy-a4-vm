# 02 · Build `qemu-ios` & the A4 Kernel

<div class="a4-meta-bar">
  <span><strong>Previous:</strong> <a href="../01-project-and-goal/">01 · Project &amp; Goal</a></span>
  <span><strong>Status:</strong> <span class="a4-st a4-st--ok">Reproducible</span></span>
  <span><strong>Next:</strong> <a href="../03-boot-a4-linux-shell/">03 · First A4 Linux Shell</a></span>
</div>

Everything is pinned in `dependencies.lock`: `qemu-ios` at `caccc2bd009c066718695ef20ac83e3541c45fcb`, and `archeYR/linux` (`apple-n90`) at `8e79d535d2068ae9b9475d2e6850a6edd67fad5b`.

## 1. Host tools (Arch Linux)

Required packages from `dependencies.lock`:

```text
git python3 make ninja meson pkg-config dtc clang lld bc bison flex cpio gzip
```

Optionally install `shellcheck` and `qemu-img`. On this host, we also keep `PATH=/usr/bin:/bin` and `LEX=/usr/bin/flex` inside the kernel build script to bypass a local `flex` wrapper.

## 2. Bootstrap pinned trees & patch

```bash
./scripts/install-git-hooks.sh    # protects main from accidental force-push / deletion
./scripts/bootstrap.sh            # safe to re-run; never touches disks/
```

`bootstrap.sh` clones `qemu-ios` and `kernel/linux-apple-n90` if missing, checks out the exact pinned commits, verifies and applies `patches/qemu/ipad1-linux-loader.patch` (only if not already applied), clones `keycodemapdb`, and restores `kernel/config/s5l8930-a4-build.config` into `kernel/build-linux-a4/.config`.

## 3. Build patched `qemu-system-arm`

```bash
./scripts/build-qemu-a4.sh
```

Verify the machine exists:

```bash
./build-qemu-ios/qemu-system-arm -M help | grep iPhone-4
```

Expected: `iPhone-4` listed under ARM machines (QEMU 11.0.5). Remember that `build-qemu-a4.sh` passes `--disable-download --disable-sdl --disable-gtk --disable-vnc --disable-opengl`: the first configure may need local `berkeley-softfloat-3` / `berkeley-testfloat-3` subprojects, and the resulting binary runs headless over serial.

## 4. Build the kernel & device tree

```bash
./scripts/build-kernel-a4.sh
dtc -I dts -O dtb \
  -o kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb \
  kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts
```

Expected artifacts:

- `kernel/build-linux-a4/arch/arm/boot/zImage` (~9.6 MiB)
- `kernel/build-linux-a4/arch/arm/boot/Image` (~24.8 MiB)
- `kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb`

Both scripts default to `-j2` (`JOBS=4` overrides it if you have headroom).

Next: [03 · First A4 Linux Shell](03-boot-a4-linux-shell.md).
