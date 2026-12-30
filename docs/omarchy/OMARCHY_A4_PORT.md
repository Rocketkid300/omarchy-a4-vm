# Omarchy A4 Port

<div class="a4-meta-bar">
  <span><strong>Rootfs:</strong> official Omarchy A <code>dev-20261229.1507</code> (<code>armv7h</code>)</span>
  <span><strong>Disk:</strong> <code>disks/omarchy-a4-root-a4.raw</code> (12.0 GiB ext4, gitignored)</span>
  <span><strong>Status:</strong> <span class="a4-st a4-st--warn">Multi-user verified · UI open</span></span>
</div>

We are booting the **unmodified official Arch Linux ARM (`armv7h`) Omarchy A userspace**, not a custom fake shell. That immediately exposes every assumption OrchardLinux makes about A5–A13 hardware when dropped onto an A4.

## Disk isolation

Three local raw images exist (all gitignored):

- `disks/omarchy-a4-root.raw` — original reconstructed artifact (never modify).
- `disks/omarchy-a4-root-work.raw` — control VM (`-M virt`) working copy.
- `disks/omarchy-a4-root-a4.raw` — dedicated A4 target copy used by `scripts/run-a4-rootfs.sh`.

## What actually works on `-M iPhone-4`

1. `initramfs-a4-rootfs.cpio.gz` polls `/dev/vda` (up to 20 s), mounts it read-write as ext4, and runs `exec switch_root /newroot /sbin/init`.
2. `systemd` boots to `Welcome to Omarchy!` and `Reached target Multi-User System` (`logs/a4-omarchy-3.log`).
3. With aggressive service masks, `logs/a4-omarchy-graphical-3.log` also starts `seatd`, `greetd`, `systemd-logind`, and hits `Reached target Graphical Interface` — ending at `omarchy-a login:` on `ttySAC0`.

## Services masked during graphical-3 experiment

To prevent hangs on missing A4 peripherals and slow TCG boots, the cmdline masked 17 units:

- Power / serial / USB gadgets: `omarchy-powerd.service`, `serial-getty@ttyGS0.service`, `serial-getty@ttyAMA0.service`, `dev-ttyAMA0.device`, `orchard-usb-network.service`, `sys-subsystem-net-devices-usb0.device`
- Zram: `dev-zram0.swap`, `systemd-zram-setup@zram0.service`
- Networking & desktop-unblockers: `NetworkManager.service`, `NetworkManager-wait-online.service`, `ModemManager.service`, `bluetooth.service`, `iwd.service`, `wpa_supplicant.service`, `avahi-daemon.service`, `systemd-hostnamed.service`, `systemd-udev-settle.service`

Notice in `logs/a4-omarchy-graphical-3.log` that D-Bus still took **1 min 51 s** to start under single-core TCG, and `Failed to listen on Hostname Service Socket` appeared because `systemd-hostnamed` was masked while its socket unit remained active.

## Why no desktop screenshot exists yet

Three separate gaps sit between `Started Greeter daemon` and a real 640×960 A4 desktop:

1. **No QEMU display backend** compiled in (`--disable-sdl --disable-gtk --disable-vnc` in `scripts/build-qemu-a4.sh`).
2. **Uninspected guest display stack** — we haven't pulled `journalctl -u greetd` / `labwc` / `quickshell` logs from the A4 boot yet to verify whether `labwc` actually opens `simpledrmdrmfb` (`/dev/dri/card0`) cleanly.
3. **Empty `/sys/class/input`** — no touchscreen or keyboard device is exposed to Linux on `-M iPhone-4` (Issue #2).
