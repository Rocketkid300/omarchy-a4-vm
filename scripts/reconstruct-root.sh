#!/usr/bin/env bash
# Reconstruct/verify the Omarchy A armv7 raw ext4 image from the published blocks artifact.
# Runs unprivileged (no loop devices, no root): e2fsck/resize2fs/e2label work on plain files.
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
DL="$PROJ/downloads"
DISKS="$PROJ/disks"
ZST="$DL/root-armv7.blocks.zst"
MAP="$DL/root-armv7.map.json"
RAW="$DISKS/omarchy-a4-root.raw"
EXPECT_SHA="52edc24a3857ff8db66cefb0f308994effe07ffae65a1b4bb0cd9c1f831ab54d"
SIZE="${ORCHARD_VM_DISK:-12G}"

mkdir -p "$DISKS" "$PROJ/logs"
LOG="$PROJ/logs/reconstruct-root.log"
exec > >(tee -a "$LOG") 2>&1
echo "=== reconstruct-root start $(date -Is) ==="

[[ -f "$MAP" ]] || { echo "missing $MAP"; exit 1; }
[[ -f "$ZST" ]] || { echo "missing $ZST"; exit 1; }

echo "--- verifying sha256 of blocks artifact"
echo "$EXPECT_SHA  $ZST" | sha256sum -c -

echo "--- decompressing and scattering blocks into sparse image"
if [[ -f "$RAW" ]]; then echo "refusing to overwrite existing $RAW (move it away first)"; exit 1; fi
zstd -dc -- "$ZST" | python3 "$PROJ/scripts/blocks-to-raw.py" "$MAP" "$RAW"

echo "--- extending to $SIZE, fsck, resize"
truncate -s "$SIZE" "$RAW"
e2fsck -fy "$RAW" || rc=$?; rc=${rc:-0}; if (( rc > 1 )); then echo "e2fsck rc=$rc"; exit "$rc"; fi
resize2fs "$RAW"
e2label "$RAW" omarchy-vm || true

echo "--- summary"
dumpe2fs -h "$RAW" 2>/dev/null | grep -E 'Filesystem volume name|Filesystem UUID|Filesystem features|Block count|Free blocks|Inode count' || true
ls -lsh "$RAW"
echo "=== reconstruct-root done $(date -Is) ==="
