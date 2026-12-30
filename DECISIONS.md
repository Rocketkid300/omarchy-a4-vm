# Decisions (ADR-style, append newest at bottom)

## D1 — Work entirely unprivileged inside ~/Projects/omarchy-a4-vm
No sudo, no pacman installs, no system changes. QEMU ARM + tools are extracted under `vm/root/`
and invoked with `LD_LIBRARY_PATH`/`QEMU_DATADIR`. All artifacts stay inside the project dir.
Status: accepted (QEMU 11.2.0 verified running).

## D2 — Use published Omarchy A armv7 root (`dev-20261229.1507`) rather than rebuilding a rootfs
The released block image is the real Omarchy A userspace (Arch Linux ARM armv7h, Labwc/Quickshell desktop).
Reconstructed with the algorithm verified from Orchard's own `simulator/prepare-vm-linux.sh`.
Status: accepted (download in progress).

## D3 — Primary VM machine: `-M virt -cpu cortex-a7 -smp 1 -m 512M` (generic ARMv7-A)
QEMU 11.2 `virt` rejects `-cpu cortex-a8` ("valid models: cortex-a7, cortex-a15, max, max-v8").
`virt` is the only machine with PCIe/virtio-gpu/blk/input/net and modern kernel support (CONFIG_ARCH_VIRT).
We label this honestly as **generic ARMv7-A (Cortex-A7 model) emulation approximating A4's class**, not A4 emulation.
Status: accepted for M4; exact-A8 and S5L8930 emulation are separate tracks (M6).

## D4 — Kernel: separate ARMv7 kernel that supports QEMU virt
ALARM `linux-armv7` and Orchard's own armv7 kernels do NOT set CONFIG_ARCH_VIRT, so they cannot boot `-M virt`.
Use Alpine `linux-virt` armv7 (kernel + modules, 26.9 MB) as the primary candidate; if unsuitable/absent features,
build mainline with `multi_v7_defconfig` + fragment using clang 23 + lld.
Status: candidate downloading.

## D5 — Disk layout: single bare ext4 image as virtio-blk `/dev/vda` (no partition table)
Matches the simulator's `root.raw` (root=/dev/vda), avoids needing a boot partition (kernel passed with `-kernel`).
Extended to 12 GiB sparse, labelled `omarchy-vm`; UUID-based `/etc/fstab`.
Status: accepted.

## D6 — Software rendering: virtio-gpu-pci 2D (no virgl), guest-side software GL
Host: `-device virtio-gpu-pci,xres=1280,yres=720 -display gtk,gl=off` (fallback `sdl,gl=off`).
Guest: start with the simulator's GLES2 software path (`WLR_RENDERER=gles2 WLR_RENDERER_ALLOW_SOFTWARE=1 LIBGL_ALWAYS_SOFTWARE=1`),
fall back to `WLR_RENDERER=pixman` + `WLR_NO_HARDWARE_CURSORS=1` if GLES2/llvmpipe fails on virtio-gpu.
Status: accepted pending test.

## D7 — Account/adaptation done offline with debugfs and/or first boot with init=/bin/sh
No loop mounts (unprivileged loop-0 is inaccessible). Use `debugfs -w`, `e2fsck`, `resize2fs`, `openssl passwd -6`,
or first boot with `init=/bin/sh`/SSH keys. Exact account state mirrors `install_device.set_account`.
Status: accepted.
