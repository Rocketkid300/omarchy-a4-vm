# Current State

<div class="a4-meta-bar">
  <span><strong>Verified:</strong> 2026-12-30</span>
  <span><strong>Base commit:</strong> <code>7bac408</code></span>
  <span><strong>Branch model:</strong> feature branch → fast-forward / PR to <code>main</code></span>
</div>

We are past "can Linux even speak over serial on an emulated Apple A4?" and right in front of the harder question: **why does `graphical.target` complete with `Started Greeter daemon`, yet produce no visible desktop?**

## Proven on `-M iPhone-4`

- **Direct Linux kernel boot (M6/M7):** `patches/qemu/ipad1-linux-loader.patch` applies cleanly to `blake-lucas/qemu-ios` commit `caccc2bd009c066718695ef20ac83e3541c45fcb` and adds `-kernel`, `-dtb`, `-initrd`, and `-append` support via `ipad1_linux_reset()` in `hw/arm/ipad1.c`.
- **BusyBox initramfs shell (M7):** `scripts/run-a4.sh` boots `Linux 6.17.0-rc1+` (`archeYR/linux` `apple-n90` commit `8e79d535d2068ae9b9475d2e6850a6edd67fad5b`) to `~ #` on `ttySAC0` (MMIO `0x82500000`, Linux irq `38`). Evidence: `logs/a4-serial-1.log`.
- **Omarchy A multi-user login (M8):** `scripts/run-a4-rootfs.sh` brings up `simpledrmdrmfb` at `0x4F700000`, probes `/dev/vda` (12.0 GiB ext4 copy `disks/omarchy-a4-root-a4.raw`), and boots systemd to `omarchy-a login:`. Evidence: `logs/a4-omarchy-3.log`.
- **Graphical target reached (M8 partial):** `logs/a4-omarchy-graphical-3.log` logs `Started Seat management daemon`, `Started Greeter daemon`, and `Reached target Graphical Interface` after masking 17 blocking units — but ends at the serial prompt with no visual proof.

## Not yet proven

- Rendered `greetd` → `labwc` → `quickshell` session on `-M iPhone-4`.
- Any guest input device (`/sys/class/input` is empty on A4).
- Native S5L8930 display or NAND/storage drivers wired to Linux (both `simplefb` and `virtio-mmio` are transitional).
- Measured A4 performance benchmarks (M10).
- End-to-end fresh-clone boot (M11; local lightweight checks pass, full QEMU/kernel rebuild on a clean box not yet timed).

## Engineering debt found during the 2026-12-30 source audit

Three concrete issues came straight out of reading `hw/arm/ipad1.c`, `include/hw/arm/s5l8930.h`, and `scripts/build-qemu-a4.sh`:

| Finding | Location | Why it matters |
|---|---|---|
| **MMIO overlap at `0xBF500000`** | `ipad1.c:1578` (`s->chipid`) vs `ipad1.c:2110` (`virtio-mmio`) | Patch comment calls `0xBF500000` unused, but `S5L8930_CHIPID_BASE` is mapped there. Works today only because Linux never reads CHIPID. |
| **Shared IRQ `0x30` (VIC1 bit `0x10`)** | `ipad1.c:1987` (`s5l8920.vxd`) vs `ipad1.c:2111` (`virtio-mmio`) | Line `1827` explicitly notes `0x30 is the VXD's`. Relocate `virtio-mmio` to a clean slot + IRQ when hardening M6. |
| **No display backend compiled in** | `scripts/build-qemu-a4.sh` (`--disable-sdl --disable-gtk --disable-vnc`) | Even when `labwc` renders into `simpledrmdrmfb`, QEMU cannot show a window or serve VNC until one backend is enabled (or QMP screendump is wired). |

!!! note "Do not mistake the control VM for A4"
    `disks/omarchy-a4-root.raw` and `scripts/run-vm.sh` (`-M virt -cpu cortex-a7`) stay intact strictly as a fallback/control baseline. A4 runs write only to `disks/omarchy-a4-root-a4.raw`.

## Next steps (in order)

1. Re-enable a display inspection path in `build-qemu-ios` (e.g., QMP screendump or VNC/SDL) without altering `-M iPhone-4` hardware semantics.
2. Boot `omarchy-a4-root-a4.raw` interactively on `ttySAC0` and capture `systemctl status greetd` plus `journalctl -b -u greetd` and seatd logs.
3. Verify `simpledrm` pixel format/connector expectations against `labwc` (pixman vs gles2).
4. Expose an input path to Linux (either transitional `virtio-input` or native S5L8930 multitouch/GPIO) so M9 can actually be tested.
5. Relocate transitional `virtio-mmio` off `0xBF500000` / IRQ `0x30` to eliminate the CHIPID and VXD collisions.
