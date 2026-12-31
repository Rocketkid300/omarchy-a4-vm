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

## D8 — A4 bring-up uses transitional virtio-mmio + simplefb/simpledrm, not native S5L8930 peripherals
`qemu-ios -M iPhone-4` lacks Linux-usably-wired NAND/USB/display/input for this bring-up. We use
three modern virtio-mmio transports (`force-legacy=false`: block `0x90000000` IRQ `0x7f`, keyboard
`0x90001000` IRQ `0x7e`, mouse `0x90002000` IRQ `0x7d`, all VIC3) and the existing `simple-framebuffer`
node at `0x4F700000` (640×960 a8r8g8b8) bound by Linux `simpledrm`. Native S5L8930 peripherals remain
the long-term target.
Status: accepted for M6-M9 bring-up (verified by boot 8).

## D9 — Modern virtio-mmio is required for virtio-input on Linux
Linux `virtio_input_probe()` rejects legacy virtio-mmio with `-ENODEV` (`VIRTIO_F_VERSION_1` required).
All three A4 virtio-mmio transports are created with `force-legacy=false`; virtio-blk also works in
modern mode. The committed patch (`patches/qemu/ipad1-linux-loader.patch`) must include this property.
Status: accepted (verified by `logs/a4-input-devices-probe.log`, `logs/a4-input-events-probe.log`).

## D10 — A4 framebuffer proof is captured via QMP `pmemsave`, not a QEMU display backend
`scripts/build-qemu-a4.sh` builds headless (`--disable-sdl --disable-gtk --disable-vnc`). The verified
M8/M9 desktop evidence is captured by QMP `pmemsave` of guest physical `0x4F700000` (2,457,600 bytes,
640×960×4, stride 2560) converted 1:1 to PNG.
Status: accepted (verified; display backend remains optional).

## D11 — A4 boot evidence and artifacts are committed; large build/runtime state is not
Logs/screenshots/patches/DTS/docs are committed as evidence. `qemu-ios/`, `kernel/linux-apple-n90/`,
`build-qemu-ios/`, `kernel/build-linux-a4/`, `disks/`, and `vm/` remain local/ignored per `.gitignore`.
Status: accepted.
