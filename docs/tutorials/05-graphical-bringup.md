# 05 · Towards an Interactive 640×960 Desktop

<div class="a4-meta-bar">
  <span><strong>Status:</strong> <span class="a4-st a4-st--gap">Experimental · M8/M9 open</span></span>
  <span><strong>Previous:</strong> <a href="../04-boot-omarchy-rootfs/">04 · Boot Omarchy Rootfs</a></span>
</div>

This chapter is honestly unfinished: `logs/a4-omarchy-graphical-3.log` proves `-M iPhone-4` can reach `Started Greeter daemon` and `Reached target Graphical Interface`, but **no desktop frame has been captured or interacted with on A4 yet**. Here is the exact playbook for closing that gap.

## What you need beforehand

- A working `omarchy-a4-root-a4.raw` copy (never touch `disks/omarchy-a4-root.raw`).
- Serial boot reaching `omarchy-a login:` via `./scripts/run-a4-rootfs.sh`.

## Step 1 — Compile a display inspection backend

Check `scripts/build-qemu-a4.sh`: it currently passes `--disable-sdl --disable-gtk --disable-vnc --disable-opengl`. Without a display backend (or QMP `screendump`), QEMU runs headless and you can never see whether `simpledrmdrmfb` painted a frame.

Reconfigure a test build (or remove `--disable-vnc` / enable QMP) so you can dump the 640×960 framebuffer without touching guest hardware semantics.

## Step 2 — Inspect the earliest failing session unit

Boot interactively on `ttySAC0` (omit `--serial file:...`) and check what `greetd`, `seatd`, and `labwc` actually logged:

```bash
systemctl status greetd seatd systemd-logind --no-pager
journalctl -b -u greetd --no-pager | tail -n 80
ls -la /dev/dri /sys/class/input /dev/fb0
```

Expected finding based on current DTS/QEMU state: `/dev/dri/card0` (from `simpledrm`) should exist, and `/sys/class/input` will be **empty**.

## Step 3 — Check software rendering & input

On the `-M virt` control VM, Omarchy A only became responsive after setting `WLR_RENDERER=pixman` + `QT_QUICK_BACKEND=software` and stopping `omarchy-powerd` (which grabs `/dev/input/event*` via `EVIOCGRAB`). Once `labwc` renders on `simpledrm`, bringing up input means either:

- **Transitional fast path:** attach `virtio-input` (separate MMIO hole & IRQ — *not* `0xBF500000` / `0x30`!).
- **Native A4 path:** wire `qemu-ios`'s existing SPI multitouch and GPIO button models into the Linux device tree and drivers.

## Open issues tracking this work

- [Issue #1 — Graphical target reached on A4 but no desktop UI](https://github.com/Rocketkid300/omarchy-a4-vm/issues/1)
- [Issue #2 — No A4 input devices exposed to Linux](https://github.com/Rocketkid300/omarchy-a4-vm/issues/2)
- [Issue #5 — udev coldplug / `/dev/ttySAC0` start jobs stall](https://github.com/Rocketkid300/omarchy-a4-vm/issues/5)
