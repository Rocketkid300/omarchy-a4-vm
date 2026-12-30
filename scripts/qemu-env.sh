#!/usr/bin/env bash
# Source this to use the project-local QEMU ARM 11.2.0 extracted from Arch packages (no root).
PROJ="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
export QEMU_ROOT="$PROJ/vm/root"
export QEMU="$QEMU_ROOT/usr/bin/qemu-system-arm"
export QEMU_IMG="$QEMU_ROOT/usr/bin/qemu-img"
export LD_LIBRARY_PATH="$QEMU_ROOT/usr/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QEMU_DATADIR="$QEMU_ROOT/usr/share/qemu"
export QEMU_MODULE_DIR="$QEMU_ROOT/usr/lib/qemu"
