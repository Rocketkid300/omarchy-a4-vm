# FAQ

## Is this running on real iPhone 4 hardware?
No. It runs in QEMU (`qemu-ios`, `-M iPhone-4`) with Apple A4/S5L8930-oriented bring-up.

## Is Omarchy fully working on A4?
No. Verified so far: initramfs shell and Omarchy multi-user/login (and graphical target reached once with masks). Interactive 640x960 desktop/input/persistence are not yet proven.

## Why virtio-mmio/simplefb?
They are transitional bring-up devices to get Linux/userspace visible quickly. They are not claims of native iPhone 4 storage/display hardware.

## Where is the disk image?
Not in git. Local images live under `disks/` and are intentionally ignored.

## Can this be reproduced from a fresh clone?
Partially. Source bootstrap/patch application and script/DTS checks are reproducible; full boot requires local disk images and built binaries.
