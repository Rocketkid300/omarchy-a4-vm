#!/usr/bin/env python3
"""Reconstruct the sparse raw ext4 disk image from Orchard's block-stream format.

Usage:
    zstd -dc root-armv7.blocks.zst | blocks-to-raw.py root-armv7.map.json out.raw

Format (confirmed from OrchardLinux/orchard simulator/prepare-vm-linux.sh):
  map.json = {"block_size":4096,"blocks":N,"ranges":[[start_block,count],...],...}
  The decompressed stream is the concatenation of count*block_size bytes for each
  range in order, each written at offset start_block*block_size in a file of
  blocks*block_size bytes. Unlisted blocks read as zero (sparse).
"""
import json
import sys

def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__, file=sys.stderr)
        return 2
    with open(sys.argv[1], "rb") as f:
        info = json.load(f)
    block = int(info["block_size"])
    total = int(info["blocks"]) * block
    src = sys.stdin.buffer
    written = 0
    with open(sys.argv[2], "wb") as disk:
        disk.truncate(total)
        for start, count in info["ranges"]:
            disk.seek(start * block)
            remaining = count * block
            while remaining:
                data = src.read(min(4 << 20, remaining))
                if not data:
                    print("ERROR: block stream ended early", file=sys.stderr)
                    return 1
                disk.write(data)
                remaining -= len(data)
                written += len(data)
        extra = src.read(1)
        if extra:
            print("ERROR: block stream is longer than its map", file=sys.stderr)
            return 1
    print(f"wrote {written} bytes into sparse image of {total} bytes ({sys.argv[2]})")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
