#!/usr/bin/env bash
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$PROJ/qemu-ios"
BUILD="$PROJ/build-qemu-ios"
JOBS="${JOBS:-2}"

if [[ ! -d "$SRC/.git" ]]; then
  echo "missing $SRC; run scripts/bootstrap.sh first" >&2
  exit 1
fi

mkdir -p "$BUILD"
cd "$BUILD"

if [[ ! -f build.ninja ]]; then
  # iPhone bring-up config: keep downloads disabled; requires local subprojects.
  # keycodemapdb/berkeley-softfloat-3/berkeley-testfloat-3 must exist under qemu-ios/subprojects.
  "$SRC/configure" \
    --target-list=arm-softmmu \
    --disable-werror \
    --disable-download \
    --enable-debug-info \
    --disable-docs \
    --disable-sdl \
    --disable-gtk \
    --disable-vnc \
    --disable-opengl
fi

ninja -j"$JOBS" qemu-system-arm
echo "built: $BUILD/qemu-system-arm"
