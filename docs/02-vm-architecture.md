# 02 — VM architecture (current primary VM)

> **Honesty label:** this is a **generic ARMv7-A virtual machine** (QEMU `virt` machine,
> Cortex-A7 CPU model, virtio devices) that boots the real **OrchardLinux Omarchy A**
> Arch Linux ARM armv7h root filesystem. It is **not** Apple A4 / S5L8930 emulation: no
> Cortex-A8, no Apple VIC/PMGR/UART/timer, no SGX535, no iPhone display/touch/storage.
> Exact-A4 work is tracked separately (M6, `docs/03-limitations.md`, `docs/research/`).

## Layers

| Layer | What runs | Files |
|---|---|---|
| Host tooling | Arch QEMU 11.2.0 ARM userland extracted locally (no root) | `vm/pkgs/`, `vm/root/`, `scripts/qemu-env.sh` |
| Machine | `-M virt,highmem=off,gic-version=2,secure=off,virtualization=off -cpu cortex-a7 -smp 1 -m 512M` | `scripts/run-vm.sh` |
| Kernel | Alpine `linux-virt 7.3.11-0-virt` armv7 zImage (`CONFIG_ARCH_VIRT=y`, virtio/ext4/drm as modules) | `kernel/alpine/x/boot/vmlinuz-virt` |
| Initramfs | Minimal busybox-static 1.38 + decompressed module tree + `/init` (modprobe `virtio_blk`, `ext4`, mount `/dev/vda`, `switch_root`) | `kernel/initramfs-init`, `kernel/initramfs-virt.cpio.gz`, `scripts/build-initramfs.sh` |
| Root disk | Bare ext4, 12 GiB sparse, label `omarchy-vm`, UUID `34e9ddbd-…a0e8`, `/dev/vda` via `virtio-blk-pci` | `disks/omarchy-a4-root.raw` |
| Rootfs | Real Omarchy A root image `dev-20261229.1507` (Arch Linux ARM armv7h, systemd 263, labwc 0.20.2, wlroots 0.20.2, Quickshell 0.3.2, greetd 0.10.3, Mesa 27, seatd) | reconstructed by `scripts/reconstruct-root.sh`, adapted by `scripts/offline-prep.sh` |
| Display | `virtio-gpu-pci` 2D (xres=1024, yres=768), host GTK window `gl=off` (no virgl) | QEMU |
| Guest renderer | Stock Omarchy software desktop: `WLR_RENDERER=pixman`, `QT_QUICK_BACKEND=software`, `LIBGL_ALWAYS_SOFTWARE=1` (session script selects it for non-listed GPU drivers) | `/usr/libexec/arch-ipad-login-session` |
| Input | `virtio-keyboard-pci` + `virtio-tablet-pci` (absolute pointer) + `virtio-mouse-pci` | QEMU |
| Network | `virtio-net-pci` + QEMU user networking, host SSH `127.0.0.1:2228 → :22` (dropbear, key-only) | QEMU |
| Entropy/clock | `virtio-rng-pci`; `pl031` RTC; ARM generic timer | QEMU |
| Session | greetd autologin `tablet` on VT1 → `arch-ipad-login-session` → labwc → Quickshell; starts locked; PIN `123456` | `docs/research/omarchy-startup-and-pin.md` |
| Control | QMP socket `run/qmp.sock`: `scripts/vmctl.py` (status, screendump, input injection) | `scripts/vmctl.py` |

## Data flow at boot

```
qemu-system-arm (host)
  ├─ -kernel vmlinuz-virt -initrd initramfs-virt.cpio.gz -append "console=ttyAMA0 … root=/dev/vda rw rootwait"
  ├─ initramfs /init: mount proc/sys/devtmpfs → modprobe virtio_blk, ext4 → mount /dev/vda → switch_root → systemd (pid 1)
  ├─ systemd (image): units from /usr/lib/systemd + /etc/systemd → display-manager.service = greetd
  ├─ udev: virtio_gpu → /dev/dri/card0, virtio_input → /dev/input/event*, virtio_net → eth0 (NetworkManager DHCP 10.0.2.15)
  ├─ greetd: autologin tablet VT1 → /usr/libexec/arch-ipad-login-session
  ├─ labwc (DRM backend via seatd, pixman renderer) → Quickshell (Qt Quick software) lock screen → desktop
  └─ orchard-ssh.service: dropbear on :22, authorized_keys from ssh/id_ed25519.pub
```

## Project scripts

| Script | Purpose |
|---|---|
| `scripts/qemu-env.sh` | Source to set `$QEMU`, `$QEMU_IMG`, `LD_LIBRARY_PATH`, `QEMU_DATADIR`, `QEMU_MODULE_DIR` |
| `scripts/reconstruct-root.sh` + `scripts/blocks-to-raw.py` | Verify and scatter `downloads/root-armv7.blocks.zst` + map → 12 GiB sparse ext4, e2fsck/resize2fs/e2label |
| `scripts/build-initramfs.sh` | Build `kernel/initramfs-virt.cpio.gz` from busybox-static + modules + `kernel/initramfs-init` |
| `scripts/offline-prep.sh [image]` | Offline (debugfs) image adaptation: modules, fstab, PIN/account/PAM, SSH key, sudo, serial getty |
| `scripts/run-vm.sh [--headless] [--mem MB] [--serial FILE] [--foreground]` | Launch VM with GTK window (default), QMP socket, hostfwd SSH 2228 |
| `scripts/vmctl.py` | QMP client: `status`, `screendump`, `key`, `text`, `move`, `click`, `quit` |

Environment overrides for `run-vm.sh`: `VM_KERNEL`, `VM_INITRD`, `VM_DISK`, `VM_APPEND`,
`VM_DISPLAY`.

## Access

- SSH: `ssh -i ssh/id_ed25519 -p 2228 -o UserKnownHostsFile=ssh/known_hosts tablet@127.0.0.1`
  (password `omarchy` on serial console only; dropbear is key-only).
- Serial log: `logs/serial.log` (or `--serial FILE`); kernel console `ttyAMA0` 115200.
- QMP: `python3 scripts/vmctl.py …` (socket `run/qmp.sock`).
- Host window: QEMU GTK window titled `QEMU (omarchy-a4-vm-generic-armv7-not-a4-emulation)`;
  under Hyprland it may be tiled; use `hyprctl dispatch togglefloating` / resize if desired.

## Why these choices

- `virt` + virtio: only QEMU ARM machine with modern PCI virtio (GPU/blk/input/net) and
  upstream kernel `CONFIG_ARCH_VIRT` support; runs unprivileged with `-kernel`.
- Alpine `linux-virt`: ALARM's and Orchard's own armv7 kernels lack `CONFIG_ARCH_VIRT`.
- Bare ext4 (no partition table): matches Orchard simulator and the published block image.
- Stock pixman software desktop instead of forcing GLES2/llvmpipe: avoids EGL/GBM on 2D
  virtio-gpu; the image's own session script already picks it for non-GPU drivers.
- 512 MB / single vCPU: closest cheap approximation of iPhone 4's 512 MB single-core A4;
  can be raised (`--mem 1024`) for experiments.
