# Decision Index

See root [`DECISIONS.md`](../../DECISIONS.md) for the canonical log. Key decisions:
- D1: Manual Linux loader in qemu-ios `ipad1.c` (not `arm_load_kernel()`).
- D2: Use qemu-ios iPhone4 machine with transitional virtio-mmio/simplefb for bring-up.
- D3: Separate A4 disk image (`omarchy-a4-root-a4.raw`) from generic virt fallback disk.
- D4: Mask known-blocking services for A4 graphical bring-up experiments.
