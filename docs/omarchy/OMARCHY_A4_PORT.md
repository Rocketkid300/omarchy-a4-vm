# Omarchy on A4 (status)

## Proven
- Omarchy rootfs boots on A4 to multi-user/login (`logs/a4-omarchy-3.log`).
- Graphical target reached with service masks; serial login prompt observed (`logs/a4-omarchy-graphical-3.log`).

## Not proven
- Interactive 640x960 desktop (greetd/labwc/quickshell) visible/usable.
- Touch/keyboard input in graphical session.
- Persistence/network on A4-native path.

## Current boot command
`scripts/run-a4-rootfs.sh` uses a separate A4 disk image (`disks/omarchy-a4-root-a4.raw` by default) and masks known-blocking services (powerd, ttyGS0/ttyAMA0, zram, orchard usb network, NetworkManager stack, hostnamed, udev-settle).

## Next checks inside image
- `systemctl status greetd labwc quickshell` / session units
- confirm display stack on `simplefb`/DRM expectations
- confirm seat/input devices exist
