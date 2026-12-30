#!/usr/bin/env bash
# Offline adaptation of the reconstructed Omarchy A root image for the QEMU VM.
# Mirrors what Orchard's install_device.set_account / set_pin / set_ssh_keys do,
# plus: kernel modules, /etc/fstab, serial getty for debugging.
# Usage: scripts/offline-prep.sh [image]
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
IMG="${1:-$PROJ/disks/omarchy-a4-root.raw}"
KVER="7.3.11-0-virt"
MODSRC="$PROJ/kernel/stage-modules/$KVER"
HOSTROOT="$PROJ/rootfs/hostprep"
CMDS="$PROJ/build/offline-prep.debugfs"
PIN="${VM_PIN:-123456}"
PASSWORD="${VM_PASSWORD:-omarchy}"

[[ -f "$IMG" ]] || { echo "missing image $IMG" >&2; exit 1; }
[[ -d "$MODSRC" ]] || { echo "missing modules $MODSRC" >&2; exit 1; }

rm -rf "$HOSTROOT"
mkdir -p "$HOSTROOT/etc/orchard" "$HOSTROOT/usr/lib/orchard" "$HOSTROOT/etc/pam.d" \
         "$HOSTROOT/etc/sudoers.d" "$HOSTROOT/home/tablet/.ssh" "$HOSTROOT/var/lib/orchard/pin-tally" \
         "$PROJ/ssh" "$PROJ/build"
chmod 755 "$HOSTROOT"

# --- SSH key for tablet@vm -----------------------------------------------------
if [[ ! -f "$PROJ/ssh/id_ed25519" ]]; then
    ssh-keygen -q -t ed25519 -N '' -C 'omarchy-a4-vm' -f "$PROJ/ssh/id_ed25519"
    chmod 600 "$PROJ/ssh/id_ed25519"
fi
pub_fields=$(awk '{print $1" "$2}' "$PROJ/ssh/id_ed25519.pub")
printf '%s\n' "$pub_fields" > "$HOSTROOT/home/tablet/.ssh/authorized_keys"

# --- PIN + password hashes ----------------------------------------------------
PINHASH=$(printf '%s' "$PIN" | openssl passwd -6 -stdin)
PWHASH=$(printf '%s' "$PASSWORD" | openssl passwd -6 -stdin)
printf 'tablet:%s\n' "$PINHASH" > "$HOSTROOT/etc/orchard/pin"

# pin-check: exact script from Orchard install_device.py PIN_CHECK
cat > "$HOSTROOT/usr/lib/orchard/pin-check" <<'EOF'
#!/bin/sh
# Lock-screen PIN check for the orchard-pin PAM service (pam_exec expose_authtok).
# The PIN arrives on stdin, NUL-terminated; /etc/orchard/pin holds user:sha512-crypt.
PATH=/usr/bin:/bin
pin=$(tr -d '\000')
case $pin in [0-9][0-9][0-9][0-9][0-9][0-9]) ;; *) exit 1 ;; esac
while IFS=: read -r user hash; do
    [ "$user" = "$PAM_USER" ] || continue
    salt=${hash#\$6\$}
    salt=${salt%%\$*}
    [ "$(printf '%s' "$pin" | openssl passwd -6 -salt "$salt" -stdin)" = "$hash" ]
    exit
done < /etc/orchard/pin
exit 1
EOF

# PIN PAM service: exact from Orchard install_device.py PIN_PAM (greetd + lock screen)
cat > "$HOSTROOT/etc/pam.d/greetd" <<'EOF'
#%PAM-1.0
# Orchard PIN: 6 digits, 5 tries, then locked for 5 minutes. It signs in at
# boot and unlocks the screen only; sudo and SSH never accept it. The lock
# runs this as the user, so the tally lives in a directory the user owns.
auth     requisite                pam_nologin.so
auth     required                 pam_faillock.so preauth dir=/var/lib/orchard/pin-tally deny=5 unlock_time=300
auth     [success=1 default=bad]  pam_exec.so quiet expose_authtok /usr/lib/orchard/pin-check
auth     [default=die]            pam_faillock.so authfail dir=/var/lib/orchard/pin-tally deny=5 unlock_time=300
auth     sufficient               pam_faillock.so authsucc dir=/var/lib/orchard/pin-tally deny=5 unlock_time=300
auth     required                 pam_deny.so
account  include                  system-local-login
session  include                  system-local-login
EOF
cp "$HOSTROOT/etc/pam.d/greetd" "$HOSTROOT/etc/pam.d/omarchy-lock-password"

# --- sudo / account -----------------------------------------------------------
printf 'tablet ALL=(ALL:ALL) NOPASSWD: ALL\n' > "$HOSTROOT/etc/sudoers.d/orchard"
: > "$HOSTROOT/var/lib/orchard/pin-tally/tablet"
# leave a marker so debugfs can create the dir before writing the file into it
: > "$HOSTROOT/var/lib/orchard/pin-tally/.keep"

# --- fstab --------------------------------------------------------------------
cat > "$HOSTROOT/etc/fstab" <<'EOF'
# /etc/fstab: static file system information (QEMU VM)
UUID=34e9ddbd-b886-48ac-ae7f-eba653f4a0e8  /  ext4  rw,relatime  0 1
EOF

# --- shadow: unlock tablet with the chosen password ---------------------------
debugfs -R 'cat /etc/shadow' "$IMG" > "$HOSTROOT/etc/shadow" 2>/dev/null
awk -F: -v OFS=: -v h="$PWHASH" '$1=="tablet"{$2=h} {print}' "$HOSTROOT/etc/shadow" > "$HOSTROOT/etc/shadow.new"
mv "$HOSTROOT/etc/shadow.new" "$HOSTROOT/etc/shadow"

# --- debugfs command file -----------------------------------------------------
{
  echo "rm /etc/fstab"
  echo "write $HOSTROOT/etc/fstab /etc/fstab"
  echo "sif /etc/fstab uid 0"
  echo "sif /etc/fstab gid 0"
  echo "sif /etc/fstab mode 0100644"

  echo "rm /etc/shadow"
  echo "write $HOSTROOT/etc/shadow /etc/shadow"
  echo "sif /etc/shadow uid 0"
  echo "sif /etc/shadow gid 0"
  echo "sif /etc/shadow mode 0100600"

  echo "rm /etc/pam.d/greetd"
  echo "write $HOSTROOT/etc/pam.d/greetd /etc/pam.d/greetd"
  echo "sif /etc/pam.d/greetd uid 0"
  echo "sif /etc/pam.d/greetd gid 0"
  echo "sif /etc/pam.d/greetd mode 0100644"

  echo "write $HOSTROOT/etc/pam.d/omarchy-lock-password /etc/pam.d/omarchy-lock-password"
  echo "sif /etc/pam.d/omarchy-lock-password uid 0"
  echo "sif /etc/pam.d/omarchy-lock-password gid 0"
  echo "sif /etc/pam.d/omarchy-lock-password mode 0100644"

  echo "write $HOSTROOT/etc/orchard/pin /etc/orchard/pin"
  echo "sif /etc/orchard/pin uid 0"
  echo "sif /etc/orchard/pin gid 1000"
  echo "sif /etc/orchard/pin mode 0100640"

  echo "write $HOSTROOT/usr/lib/orchard/pin-check /usr/lib/orchard/pin-check"
  echo "sif /usr/lib/orchard/pin-check uid 0"
  echo "sif /usr/lib/orchard/pin-check gid 0"
  echo "sif /usr/lib/orchard/pin-check mode 0100755"

  echo "write $HOSTROOT/etc/sudoers.d/orchard /etc/sudoers.d/orchard"
  echo "sif /etc/sudoers.d/orchard uid 0"
  echo "sif /etc/sudoers.d/orchard gid 0"
  echo "sif /etc/sudoers.d/orchard mode 0100440"

  echo "mkdir /var/lib/orchard"
  echo "sif /var/lib/orchard uid 0"
  echo "sif /var/lib/orchard gid 0"
  echo "sif /var/lib/orchard mode 040755"
  echo "mkdir /var/lib/orchard/pin-tally"
  echo "sif /var/lib/orchard/pin-tally uid 1000"
  echo "sif /var/lib/orchard/pin-tally gid 1000"
  echo "sif /var/lib/orchard/pin-tally mode 040700"
  echo "write $HOSTROOT/var/lib/orchard/pin-tally/tablet /var/lib/orchard/pin-tally/tablet"
  echo "sif /var/lib/orchard/pin-tally/tablet uid 1000"
  echo "sif /var/lib/orchard/pin-tally/tablet gid 1000"
  echo "sif /var/lib/orchard/pin-tally/tablet mode 0100600"

  echo "mkdir /home/tablet/.ssh"
  echo "sif /home/tablet/.ssh uid 1000"
  echo "sif /home/tablet/.ssh gid 1000"
  echo "sif /home/tablet/.ssh mode 040700"
  echo "write $HOSTROOT/home/tablet/.ssh/authorized_keys /home/tablet/.ssh/authorized_keys"
  echo "sif /home/tablet/.ssh/authorized_keys uid 1000"
  echo "sif /home/tablet/.ssh/authorized_keys gid 1000"
  echo "sif /home/tablet/.ssh/authorized_keys mode 0100600"

  # serial console login for debugging (tablet / $PASSWORD)
  echo "symlink /etc/systemd/system/getty.target.wants/serial-getty@ttyAMA0.service /usr/lib/systemd/system/serial-getty@.service"

  # kernel modules matching the Alpine linux-virt kernel
  echo "mkdir /usr/lib/modules"
  echo "mkdir /usr/lib/modules/$KVER"
  ( cd "$MODSRC" && find . -mindepth 1 -type d | sort ) | while read -r d; do
      echo "mkdir /usr/lib/modules/$KVER/${d#./}"
  done
  ( cd "$MODSRC" && find . -mindepth 1 \( -type f -o -type l \) | sort ) | while read -r f; do
      rel="${f#./}"
      if [[ "$rel" == "vmlinuz" ]]; then continue; fi
      echo "write $MODSRC/$rel /usr/lib/modules/$KVER/$rel"
      echo "sif /usr/lib/modules/$KVER/$rel uid 0"
      echo "sif /usr/lib/modules/$KVER/$rel gid 0"
      echo "sif /usr/lib/modules/$KVER/$rel mode 0100644"
  done
  # set all module directories root:root 0755 (created by debugfs)
  ( cd "$MODSRC" && find . -mindepth 1 -type d | sort ) | while read -r d; do
      p="/usr/lib/modules/$KVER/${d#./}"
      echo "sif $p uid 0"
      echo "sif $p gid 0"
      echo "sif $p mode 040755"
  done
  echo "sif /usr/lib/modules uid 0"
  echo "sif /usr/lib/modules gid 0"
  echo "sif /usr/lib/modules mode 040755"
  echo "sif /usr/lib/modules/$KVER uid 0"
  echo "sif /usr/lib/modules/$KVER gid 0"
  echo "sif /usr/lib/modules/$KVER mode 040755"
} > "$CMDS"

echo "debugfs command file: $CMDS ($(wc -l < "$CMDS") commands)"
# Apply. debugfs -w -f aborts the whole script on the first error; filter the
# expected noise and fail if any command errored.
out=$(debugfs -w -f "$CMDS" "$IMG" 2>&1) || { printf '%s\n' "$out" | tail -30; exit 1; }
if printf '%s\n' "$out" | grep -qiE '^(write|mkdir|rm|symlink|sif): .*(error|not found|already exists|No such file)|File exists|Ext2 inode is already in use'; then
    printf '%s\n' "$out" | grep -iE 'error|not found|already exists|No such file|in use' | head -20
    exit 1
fi
echo "offline prep applied to $IMG"
