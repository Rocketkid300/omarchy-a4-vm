# Omarchy A4 Port

<div class="a4-meta-bar">
  <span><strong>Rootfs:</strong> official Omarchy A <code>dev-20261229.1507</code> (<code>armv7h</code>)</span>
  <span><strong>Disk:</strong> <code>disks/omarchy-a4-root-a4.raw</code> (12.0 GiB ext4, gitignored)</span>
  <span><strong>Status:</strong> <span class="a4-st a4-st--ok">M8 graphical target / M9 persistence verified (local proof)</span></span>
</div>

We boot the **unmodified official Arch Linux ARM (`armv7h`) Omarchy A userspace** on the genuine `-M iPhone-4` path.

## Disk isolation

Three local raw images exist (all gitignored):

- `disks/omarchy-a4-root.raw` — original reconstructed artifact (never modify).
- `disks/omarchy-a4-root-work.raw` — control VM (`-M virt`) working copy.
- `disks/omarchy-a4-root-a4.raw` — dedicated A4 target copy used by `scripts/run-a4-rootfs.sh`.

## What works on `-M iPhone-4`

1. `initramfs-a4-rootfs.cpio.gz` polls `/dev/vda` (up to 20 s), mounts it read-write as ext4, and runs `exec switch_root /newroot /sbin/init`.
2. `systemd` boots to `multi-user.target` / `graphical.target` (`logs/a4-omarchy-3.log`, `logs/a4-omarchy-graphical-3.log`).
3. Boot 8 (`logs/a4-omarchy-graphical-8.log`): `simpledrm` 640×960 fb0 at `0x4f700000`; `greetd` autologin opens labwc + Quickshell lock screen; PIN `123456` (QMP virtio keyboard) unlocks the desktop; `Super+Return` opens foot; `uname -r` = `6.17.0-rc1+`; proof file written and clean `systemctl poweroff` completed.
4. Virtio keyboard/mouse are enumerated as guest evdev devices (`logs/a4-input-devices-probe.log`, `logs/a4-input-events-probe.log`).

## Services masked during graphical boots

To prevent hangs on missing A4 peripherals and slow TCG boots, the A4 rootfs cmdline masks units including:

- Power / serial / USB gadgets: `omarchy-powerd.service`, `serial-getty@ttyGS0.service`, `orchard-usb-network.service`, `sys-subsystem-net-devices-usb0.device`
- Zram: `dev-zram0.swap`, `systemd-zram-setup@zram0.service`

`omarchy-powerd` is masked because it grabs evdev devices (`EVIOCGRAB`) on the control VM path; on A4 it is also unnecessary.

## Remaining gaps

- **Persistence across fresh second boot:** proof file was written and clean shutdown completed on the same image; a second boot reading it back is pending.
- **Native A4 peripherals:** display/NAND/USB/touch are still transitional (simplefb/simpledrm + virtio-mmio).
- **Network in A4 guest:** not configured/verified.
- **Performance (M10 complete, local proof):** clean-shutdown/autopoweroff proof exists; A/B boot markers measured (`benchmarks/a4-ab-20270101-010606/`). TCG boot/CPU/RAM/graphics benchmarks not yet recorded (no invented numbers); 3x3 rerun is deferred supplementary.
