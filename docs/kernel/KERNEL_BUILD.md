# Kernel Build & Configuration

<div class="a4-meta-bar">
  <span><strong>Tree:</strong> <code>archeYR/linux</code> @ <code>apple-n90</code> (<code>8e79d535</code>)</span>
  <span><strong>Version:</strong> <code>6.17.0-rc1+</code></span>
  <span><strong>Toolchain:</strong> Clang 23.1.4 / LLD 23.1.7</span>
</div>

We build `archeYR/linux` branch `apple-n90` (pinned at `8e79d535d2068ae9b9475d2e6850a6edd67fad5b`) out-of-tree into `kernel/build-linux-a4/` using LLVM/Clang. All shell- and rootfs-critical drivers are compiled **built-in (`=y`)** so neither initramfs needs kernel modules.

## Verified key options (`kernel/config/s5l8930-a4-build.config`)

| Option | Value | Why it matters |
|---|---|---|
| `CONFIG_ARCH_S5L8930` | `y` | Enables Apple A4 / S5L8930 platform support. |
| `CONFIG_CPU_V7`, `CONFIG_VFP`, `CONFIG_VFPv3`, `CONFIG_NEON` | `y` | Required by Arch Linux ARM `armv7h` userspace (Omarchy A). |
| `CONFIG_ARM_VIC`, `CONFIG_ARM_VIC_NR` | `y`, `4` | Matches the 4× daisy-chained PL192 VICs. |
| `CONFIG_CLKSRC_APPLE_S5L8930` | `y` | PMGR event timer clocksource/clockevent driver (`0xBF102000`). |
| `CONFIG_SERIAL_SAMSUNG`, `CONFIG_SERIAL_SAMSUNG_CONSOLE` | `y` | Provides `earlycon=s5l` and `ttySAC0` console (`UARTS=4`). |
| `CONFIG_CMDLINE` | `""` | Overrides upstream `CMDLINE_EXTEND` so QEMU `-append` controls boot args cleanly. |
| `CONFIG_BLK_DEV_INITRD`, `CONFIG_DEVTMPFS`, `CONFIG_DEVTMPFS_MOUNT` | `y` | Boots the gzip cpio initramfs and populates `/dev` early. |
| `CONFIG_VIRTIO_MMIO`, `CONFIG_VIRTIO_MMIO_CMDLINE_DEVICES`, `CONFIG_VIRTIO_BLK` | `y` | Transitional `/dev/vda` rootfs mount during bring-up. |
| `CONFIG_DRM_SIMPLEDRM` | `y` | Exposes `simple-framebuffer` (`0x4F700000`) as `/dev/fb0` / DRM minor 0. |
| `CONFIG_EXT4_FS` (+ POSIX ACL / Security) | `y` | Mounts `omarchy-a4-root-a4.raw` with systemd/SELinux/ACL support. |

## Building

```bash
./scripts/bootstrap.sh          # clones pinned linux-apple-n90 & restores .config
./scripts/build-kernel-a4.sh    # ARCH=arm LLVM=1 -j2 zImage
```

`scripts/build-kernel-a4.sh` intentionally forces `PATH=/usr/bin:/bin` and `LEX=/usr/bin/flex` because this host originally had a wrapper script named `flex` earlier in `PATH`. Outputs land at `kernel/build-linux-a4/arch/arm/boot/zImage` (~9.6 MiB) and `Image` (~24.8 MiB).
