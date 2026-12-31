# Current State

<div class="a4-meta-bar">
  <span><strong>Verified:</strong> 2026-12-31</span>
  <span><strong>Base commit (main):</strong> <code>65e5094</code> (+ local M10 commits <code>49313f6</code>, <code>0b3c79d</code>)</span>
  <span><strong>Branch model:</strong> feature branch → fast-forward / PR to <code>main</code></span>
</div>

`-M iPhone-4` boots the real Omarchy A ARMv7 userspace to a visible, unlocked, interactive 640×960 desktop. Persistence across a fresh A4 boot is verified (M9). M10/M11 are in progress: one noisy A/B boot-timing observation exists and a controlled 3x3 benchmark is running; reproducibility/docs are being tightened. The A4 path still relies on transitional bring-up aids (`simpledrm`/simplefb scanout, virtio-mmio block/input); native S5L8930 display/NAND/USB/touch and in-guest networking remain open.

## Proven on `-M iPhone-4`

- **Direct Linux kernel boot (M6/M7):** `patches/qemu/ipad1-linux-loader.patch` applies cleanly to `blake-lucas/qemu-ios` commit `caccc2bd009c066718695ef20ac83e3541c45fcb` and adds `-kernel`, `-dtb`, `-initrd`, and `-append` support via `ipad1_linux_reset()` in `hw/arm/ipad1.c`.
- **BusyBox initramfs shell (M7):** `scripts/run-a4.sh` boots `Linux 6.17.0-rc1+` (`archeYR/linux` `apple-n90` commit `8e79d535d2068ae9b9475d2e6850a6edd67fad5b`) to `~ #` on `ttySAC0` (MMIO `0x82500000`, Linux irq `38`). Evidence: `logs/a4-serial-1.log`.
- **Omarchy A multi-user + graphical target (M8):** `scripts/run-a4-rootfs.sh` brings up `simpledrmdrmfb` at `0x4F700000`, probes `/dev/vda` (12.0 GiB ext4 copy `disks/omarchy-a4-root-a4.raw`), and reaches `graphical.target` / `omarchy-a login:` on serial. Evidence: `logs/a4-omarchy-3.log`, `logs/a4-omarchy-graphical-3.log`.
- **Virtio input (M9):** three modern (`force-legacy=false`) virtio-mmio transports — block `0x90000000` / IRQ `0x7f` (VIC3:31), keyboard `0x90001000` / IRQ `0x7e` (VIC3:30), mouse `0x90002000` / IRQ `0x7d` (VIC3:29). Guest probes show `QEMU Virtio Keyboard` → `event0`, `QEMU Virtio Mouse` → `event1`; QMP key/pointer events observed in evdev. Evidence: `logs/a4-input-devices-probe.log`, `logs/a4-input-events-probe.log`.
- **Visible, unlocked, interactive desktop (M8/M9):** `simpledrm` 640×960 fb0 at `0x4f700000`; `greetd` autologin → labwc → Quickshell lock screen; PIN `123456` entered via QMP virtio keyboard; desktop unlocked; `Super+Return` opened foot; `uname -r` = `6.17.0-rc1+`; `touch a4-desktop-proof.txt` + `ls -l` confirmed in guest and host-side via read-only `debugfs`; `systemctl poweroff` clean (A4 has no poweroff device; QEMU halted). Evidence: `logs/a4-omarchy-graphical-8.log`, `logs/a4-omarchy-graphical-8-journal.txt`, `docs/screenshots/a4-{lock-screen,lock-pin-filled,desktop,terminal-uname,terminal-proof,shutdown-labwc-log}.png`.
- **Persistence across a fresh A4 boot (M9):** boot-9 booted the same disk to graphical target and completed a clean guest reboot (`logs/a4-m9-persist-boot9-20261231-112549.log`); boot-10 mounted the same disk read-only inside the guest and confirmed `/home/tablet/a4-desktop-proof.txt` exists (size 0, UID 1000, Dec 30 2026) (`logs/a4-m9-persist-boot10-proof-20261231-112549.log`).

## Not yet proven

- Native S5L8930 display/LCD controller, NAND, USB, or touch (I2C/SPI) drivers wired to Linux.
- Network inside the A4 guest.
- Controlled M10 A4 performance benchmarks (3x3 A/B running; no final claim yet).
- End-to-end fresh-clone boot (M11).

## Engineering debt / known gaps

| Finding | Location | Status |
|---|---|---|
| **MMIO overlap at `0xBF500000` (chipid vs virtio-mmio)** | `qemu-ios/hw/arm/ipad1.c` | **Resolved (M6 hardening).** virtio-mmio moved to `0x90000000` (free hole above DART2); DTB node updated. |
| **Shared IRQ `0x30` (VXD vs virtio-mmio)** | `qemu-ios/hw/arm/ipad1.c` | **Resolved (M6 hardening).** virtio-mmio uses IRQ `0x7f` (VIC3:31); VXD keeps `0x30`. |
| **Headless QEMU build** | `scripts/build-qemu-a4.sh` (`--disable-sdl --disable-gtk --disable-vnc`) | Open by choice. Framebuffer is captured via QMP `pmemsave`; enabling a display backend is optional for interactive local debugging. |
| **Transitional virtio/simplefb** | `ipad1.c`, DTS | Open. Required until native S5L8930 block/display/input drivers exist. |
| **No A4 poweroff device** | `qemu-ios` A4 machine | Open. `systemctl poweroff` reaches clean halt; QEMU process is quit via QMP `quit`. |

!!! note "Control VM is not A4"
    `disks/omarchy-a4-root.raw` and `scripts/run-vm.sh` (`-M virt -cpu cortex-a7`) remain a fallback/control baseline. A4 runs write only to `disks/omarchy-a4-root-a4.raw`.

## Next steps (in order)

1. Finish controlled M10 3x3 A/B (original vs network-masked), record host CPU/RAM/load + clean shutdown evidence, then publish results.
2. Fix/document `libsndio.so.7` runtime compatibility for the qemu-ios binary (launcher shim committed locally; rebuild/packaging decision pending).
3. M11 reproducibility: fresh-clone/bootstrap/build/CI validation and artifact-manifest coverage.
4. Reduce transitional bring-up aids: native S5L8930 display, storage, USB/touch/input paths.
5. Add network inside the A4 guest (virtio-net or USB gadget path) if feasible.
