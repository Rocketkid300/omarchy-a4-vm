#!/usr/bin/env bash
# Reproducible bootstrap for omarchy-a4-vm.
# Safe to re-run: does not delete existing worktrees; does not touch disks.
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJ"

QEMU_URL="https://github.com/blake-lucas/qemu-ios.git"
QEMU_COMMIT="caccc2bd009c066718695ef20ac83e3541c45fcb"
QEMU_DIR="$PROJ/qemu-ios"
QEMU_PATCH="$PROJ/patches/qemu/ipad1-linux-loader.patch"

KERNEL_URL="https://github.com/archeYR/linux.git"
KERNEL_COMMIT="8e79d535d2068ae9b9475d2e6850a6edd67fad5b"
KERNEL_BRANCH="apple-n90"
KERNEL_DIR="$PROJ/kernel/linux-apple-n90"
KERNEL_CONFIG="$PROJ/kernel/config/s5l8930-a4-build.config"

need() { command -v "$1" >/dev/null 2>&1 || { echo "missing required tool: $1" >&2; exit 1; }; }
echo "== checking host tools =="
for t in git python3 make ninja meson pkg-config dtc clang ld.lld cpio gzip flex bison bc; do need "$t"; done
# prefer real flex (this host has a ~/.local/bin/flex wrapper)
if command -v /usr/bin/flex >/dev/null 2>&1; then export LEX=/usr/bin/flex; fi

echo "== qemu-ios =="
if [[ ! -d "$QEMU_DIR/.git" ]]; then
  git clone "$QEMU_URL" "$QEMU_DIR"
fi
git -C "$QEMU_DIR" fetch --all --tags || true
git -C "$QEMU_DIR" checkout "$QEMU_COMMIT"
echo "qemu-ios at $(git -C "$QEMU_DIR" rev-parse --short HEAD)"
# apply patch only if not already applied
if git -C "$QEMU_DIR" apply --check "$QEMU_PATCH" >/dev/null 2>&1; then
  git -C "$QEMU_DIR" apply "$QEMU_PATCH"
  echo "applied qemu patch"
elif git -C "$QEMU_DIR" apply -R --check "$QEMU_PATCH" >/dev/null 2>&1; then
  echo "qemu patch already applied"
else
  echo "ERROR: qemu patch does not apply cleanly" >&2
  git -C "$QEMU_DIR" status --short | head -10
  exit 1
fi
# subprojects needed for --disable-download builds
if [[ ! -d "$QEMU_DIR/subprojects/keycodemapdb/.git" && ! -f "$QEMU_DIR/subprojects/keycodemapdb/README" ]]; then
  rm -rf "$QEMU_DIR/subprojects/keycodemapdb"
  git clone https://gitlab.com/qemu-project/keycodemapdb.git "$QEMU_DIR/subprojects/keycodemapdb"
  git -C "$QEMU_DIR/subprojects/keycodemapdb" checkout f5772a62ec52591ff6870b7e8ef32482371f22c6
fi
# berkeley softfloat/testfloat: wrapped by qemu; clone pinned revisions for --disable-download builds.
if [[ ! -d "$QEMU_DIR/subprojects/berkeley-softfloat-3/.git" && ! -f "$QEMU_DIR/subprojects/berkeley-softfloat-3/meson.build" ]]; then
  rm -rf "$QEMU_DIR/subprojects/berkeley-softfloat-3"
  git clone https://gitlab.com/qemu-project/berkeley-softfloat-3.git "$QEMU_DIR/subprojects/berkeley-softfloat-3"
  git -C "$QEMU_DIR/subprojects/berkeley-softfloat-3" checkout b64af41c3276f97f0e181920400ee056b9c88037
fi
if [[ ! -d "$QEMU_DIR/subprojects/berkeley-testfloat-3/.git" && ! -f "$QEMU_DIR/subprojects/berkeley-testfloat-3/meson.build" ]]; then
  rm -rf "$QEMU_DIR/subprojects/berkeley-testfloat-3"
  git clone https://gitlab.com/qemu-project/berkeley-testfloat-3.git "$QEMU_DIR/subprojects/berkeley-testfloat-3"
  git -C "$QEMU_DIR/subprojects/berkeley-testfloat-3" checkout e7af9751d9f9fd3b47911f51a5cfd08af256a9ab
fi

echo "== kernel =="
if [[ ! -d "$KERNEL_DIR/.git" ]]; then
  mkdir -p "$(dirname "$KERNEL_DIR")"
  git clone --branch "$KERNEL_BRANCH" "$KERNEL_URL" "$KERNEL_DIR"
fi
git -C "$KERNEL_DIR" fetch --all --tags || true
git -C "$KERNEL_DIR" checkout "$KERNEL_COMMIT"
mkdir -p "$PROJ/kernel/build-linux-a4"
cp "$KERNEL_CONFIG" "$PROJ/kernel/build-linux-a4/.config"
echo "restored kernel config to kernel/build-linux-a4/.config"

echo "== done =="
echo "Next: scripts/build-qemu-a4.sh && scripts/build-kernel-a4.sh"
