# Omarchy A (armv7 root image) startup chain, PIN/account state, simulator notes

Status: verified against the downloaded root image (`dev-20261229.1507`) and Orchard's
`install_device.py` / `simulator` sources cloned under `/tmp/opencode/research/`.
Supersedes the session-only reports from Iceman subagents `orchard-sim` and `omarchy-root2`
(their findings are folded in here; the full transcripts were not saved verbatim).

## Boot → desktop chain (verified in image)

1. systemd default target is graphical via `/etc/systemd/system/display-manager.service` →
   `/usr/lib/systemd/system/greetd.service` (`greetd -F` style, VT1, user `greeter`).
2. `/etc/greetd/config.toml`: VT 1, `service = "greetd-autologin"`, initial session
   `command = "/usr/libexec/arch-ipad-login-session"`, `user = "tablet"`.
3. `/etc/pam.d/greetd-autologin` lets only `tablet` in with `pam_succeed_if` + `pam_permit`.
   The stock `/etc/pam.d/greetd` was replaced by Orchard's **PIN PAM stack** at install
   (`install_device.py: PIN_PAM`) so greetd's own auth and the lock screen both check the PIN.
4. `/usr/libexec/arch-ipad-login-session` (bash, ~19.8 KB):
   - requires `XDG_VTNR=1`, `USER=tablet`, no `SSH_CONNECTION`, an active logind session and
     `$XDG_RUNTIME_DIR/bus`;
   - exports `OMARCHY_PATH=/usr/share/omarchy`, `XDG_SESSION_TYPE=wayland`,
     `XDG_CURRENT_DESKTOP=labwc`, **`WLR_RENDERER=pixman QT_QUICK_BACKEND=software
     QT_QPA_PLATFORM=wayland`**, `LIBGL_ALWAYS_SOFTWARE=1`, `LIBSEAT_BACKEND=seatd`,
     `MALLOC_ARENA_MAX=2`, `OMARCHY_TOUCH_MODE=1`, `WLR_LIBINPUT_NO_DEVICES=1`;
   - GPU path only triggers for render-node drivers `powervr | agx | apple-sgx | msm_mdp |
     msm_dpu | mdp4 | lima | panfrost` (so `virtio_gpu` stays on the **software desktop**);
   - runs `omarchy-migrate`, `systemctl --user import-environment …`, `arch-ipad-first-theme`,
     `omarchy-toggle-maximize-windows --apply`, `arch-ipad-touch-output`;
   - `export OMARCHY_START_LOCKED=1`, then loops `/usr/bin/labwc -m`; if labwc ends within
     10 s three times the script exits 1 and greetd falls back to `omarchy-session-failed`
     (`logger …; exec sleep infinity`).
5. Quickshell (`qs`, `quickshell 0.3.2`) is started by labwc config and draws the shell and the
   lock screen (`plugins/lock/Service.qml`); `OMARCHY_START_LOCKED=1` makes it come up locked.
6. Default user `tablet` (uid/gid 1000, home `/home/tablet`, shell `/bin/bash`).

## What the installer adds (source: `orchard/boot/initramfs/install/install_device.py`)

`set_account()` → `set_ssh_keys()`, `chpasswd`, optional `sudoers.d/orchard`, `set_pin()`.

- SSH: `/home/tablet/.ssh/authorized_keys` (dir 0700, file 0600, both `tablet:tablet`).
  `orchard-ssh.service` (`/usr/lib/systemd/system/orchard-ssh.service`) is enabled:
  `/usr/bin/dropbear -F -E -R -s -g -W 4194304 -K 30 -p 0.0.0.0:22 -p [::]:22 -P /run/dropbear.pid`.
  `-R`: host keys generated into `/etc/dropbear` on first boot; `-s -g`: **key-only**, no
  password logins.
- Password: `chpasswd` for `tablet` (stock image shadow has `tablet:!` locked). Needed for sudo
  unless `passwordless_sudo`.
- PIN: `set_pin()` writes:
  - `/etc/orchard/pin` `tablet:<openssl passwd -6 of PIN>` mode 0640 `root:tablet`;
  - `/var/lib/orchard/pin-tally/` mode 0700 `tablet:tablet` + empty file `tablet` 0600
    (`pam_faillock` tally; 5 tries, 300 s lockout);
  - `/usr/lib/orchard/pin-check` mode 0755 (shell script, PIN on stdin NUL-terminated,
    regex `[0-9]{6}`, compares SHA-512 crypt against `/etc/orchard/pin`);
  - `/etc/pam.d/greetd` **and** `/etc/pam.d/omarchy-lock-password` = PIN PAM stack:
    `pam_nologin`, `pam_faillock preauth`, `pam_exec … pin-check`, `pam_faillock authfail/authsucc`,
    `pam_deny`, then `account/session include system-local-login`.
- `orchard-usb-network.service` is enabled and `BindsTo=sys-subsystem-net-devices-usb0.device`
  (runs `/usr/lib/orchard/busybox udhcpd` after `/usr/libexec/orchard-usb-network`). It is for
  the iPhone/iPad USB gadget; on QEMU `virt` there is no `usb0`, so the unit/device wait can
  stall boot for the 3-minute device timeout unless masked.

## What the stock root image lacks

- No `/usr/lib/modules` and no kernel (kernel is supposed to live at
  `/usr/lib/modules/<ver>/vmlinuz`; Orchard's `kernel_version()` expects exactly one).
- No `/etc/orchard/pin`, no `/usr/lib/orchard/pin-check`, no `/etc/pam.d/omarchy-lock-password`,
  no `/var/lib/orchard`, no `/home/tablet/.ssh`.
- `/etc/fstab` is comments only.
- `/etc/shadow` has `tablet:!` (locked password).

## Our VM adaptation (`scripts/offline-prep.sh`, all offline via debugfs)

- password `omarchy` for `tablet` (shadow `$6$` hash), `sudoers.d/orchard` NOPASSWD;
- PIN `123456` (override with `VM_PIN`), all PIN files/dirs/perms exactly as `set_pin()`;
- `/home/tablet/.ssh/authorized_keys` = project key `ssh/id_ed25519.pub` (generated locally);
- `/etc/fstab`: `UUID=34e9ddbd-b886-48ac-ae7f-eba653f4a0e8 / ext4 rw,relatime 0 1`;
- Alpine `7.3.11-0-virt` modules + generated `modules.dep*` into `/usr/lib/modules/7.3.11-0-virt/`;
- enabled `serial-getty@ttyAMA0.service` for console login during bring-up.

## Simulator baseline (Orchard `simulator/`, QEMU `-M virt` armv7)

- kernel cmdline baseline: `root=/dev/vda rootwait rw console=ttyAMA0 quiet fbcon=map:9
  vt.global_cursor_default=0`; SSH forwarded `127.0.0.1:2228 → 22`.
- Disk reconstruction: blocks artifact (`*.blocks.zst` + `*.map.json`) scattered into a sparse
  image at `start*4096`, extended to 12 GiB, `e2fsck -fy`, `resize2fs`, `e2label`.
- `simulator-gpu` sed patch for devices with a real GPU driver inserts before
  `export OMARCHY_START_LOCKED=1` in `/usr/libexec/arch-ipad-login-session`:
  `export WLR_RENDERER=gles2 WLR_RENDERER_ALLOW_SOFTWARE=1; unset QT_QUICK_BACKEND # orchard-simulator-gpu`.
  Not needed on QEMU `virtio-gpu` (2D, no virgl): the stock `pixman` software path is selected.
- Helper restart: stop greetd, `pkill arch-ipad-login-session/labwc/quickshell`,
  `rm -f /run/greetd.run`, start greetd.
