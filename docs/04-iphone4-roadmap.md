# 04 — Real iPhone 4 (A4 / S5L8930 / n90ap): safe roadmap

> **Status: research and planning only. Nothing in this document has been executed on
> any phone. No device was connected, flashed, restored or modified for this project.**
> Full evidence report: `docs/research/iphone4-install-roadmap.md`,
> `docs/research/a4-boot-chain.md`, `docs/research/a4-hardware-and-qemu-models.md`,
> `docs/research/remnants-and-prior-attempts.md`.

## Bottom line

- **What is realistic today (tethered, RAM-only):**
  1. DFU → **limera1n** (SHAtter; *not* checkm8 — checkm8 does not support A4) → load
     **archeYR/openiBoot** (`PLATFORM=IPHONE4`) → console. No NAND writes.
  2. Upload a Linux kernel from **archeYR/linux branch `apple-n90`** (Cortex-A8, S5L8930
     mach, PL192 VIC ×4, UART0 @0x82500000, timer @0xBF102000, 512 MB RAM, simplefb,
     DWC2 USB peripheral) with a tiny initramfs → serial/USB-gadget shell.
  3. Optionally the experimental **atoll-os/iphone4-linux** patches (display/DRM, touch,
     Wi-Fi BCM4329, PMU/backlight/buttons, Sxmo on a RAM squashfs). These are
     self-described work-in-progress / AI-assisted / not independently reviewed — treat
     as demo claims, not as a stable platform.
- **What is NOT realistic / not advisable now:**
  - Installing the 12 GB Omarchy A root image on iPhone 4 NAND. OpeniBoot's A4 port
    explicitly warns that NAND-write functions on A4 can force a restore or permanently
    damage NAND blocks; there is no mature A4 NAND/FTL Linux storage driver; the phone has
    16 GB shared with iOS 7.1.2 (~3.8 GB free).
  - Orchard's normal A5–A13 install flow (checkm8 / pongo / m1n1 / kDFU): none of these
    apply to A4. Orchard has no `s5l8930`/`n90` chip/device support (issue
    `OrchardLinux/orchard#927` is open with no reply).
  - A full Arch + Labwc + Quickshell desktop in 512 MB RAM with software rendering: the
    generic VM here itself needs careful tuning; on the phone there is additionally no
    storage path and incomplete drivers. Running Omarchy A on real iPhone 4 is a separate
    porting project (boot/storage/drivers/memory), not an install task.

## Stage-by-stage roadmap (if the user ever chooses to proceed)

### Stage 0 — Safety baseline (before touching the phone)
1. Back up iOS data (photos/contacts). Assume any bootloader experiment can force a
   restore.
2. Verify DFU entry/recovery: Power+Home ~10 s until screen black, release Power, keep
   Home ~10 s (DFU is in boot ROM and survives bad RAM boots).
3. Prepare a restore path: iTunes on a compatible OS or `idevicerestore`-family tools.
   **Caveat:** iOS 7.1.2 is not generally signed any more; restoring to it may require
   saved SHSH/APTicket blobs. Do not start if losing iOS 7.1.2 or data is unacceptable.
4. Gather sources: `archeYR/openiBoot`, `archeYR/syringe`, `archeYR/linux` (`apple-n90`),
   `atoll-os/iphone4-linux`; extract firmware from *your own*
   `iPhone3,1_7.1.2_11D257_Restore.ipsw` (iBSS, Wi-Fi/touch firmware) — Apple firmware is
   not redistributable.
- **Checkpoint:** you can enter and leave DFU and have a tested restore plan.
- **Rollback:** DFU restore.

### Stage A — openiBoot console (tethered, no NAND writes)
1. Build openiBoot for iPhone 4 (`PLATFORM=IPHONE4`, `MACH_ID=3563`) and syringe payloads.
2. Put the phone in DFU, run `loadibec`/limera1n to upload openiBoot; wait for USB
   `0525:1280`; attach with `oibc`, confirm console.
3. **Never** run openiBoot NAND-write/install functions on A4.
- **Checkpoint:** openiBoot menu/console answers over USB.
- **Rollback:** unplug / force reboot (Power+Home) → iOS unchanged (nothing persisted).

### Stage B — Linux RAM shell (tethered)
1. Build `s5l8930_defconfig` kernel from `apple-n90` (zImage + `s5l8930-apple-n90.dtb`)
   with an ARM cross toolchain; build a tiny busybox initramfs with a console/USB-gadget
   shell.
2. Boot via openiBoot Linux loader (ATAGS at 0x100, initrd at 0x48000000) **or** the
   atoll-os proven shape: upload zImage @0x04000000, DTB @0x0f000000, stub @0x0d000000
   over OiBC, `go 0x0d000000`; shell over USB ethernet gadget (10.0.0.2:2323) or serial.
3. Baseline `apple-n90` gives: UART console, timer, VIC, simplefb, DWC2 gadget, ramoops.
   No touch/Wi-Fi/PMU/NAND/storage/GPU.
- **Checkpoint:** `uname -a` / dmesg on the phone. **Rollback:** reboot → iOS.

### Stage C — Experimental display/input demo (still RAM-only, optional)
- Use atoll-os patches + custom DTS + firmware from your own IPSW (touch Z2, BCM4329
  SDIO, PMU/backlight/battery/buttons, SGX535 2D/fb). Run Sxmo from a RAM squashfs.
- Treat as unreviewed/experimental; validate each subsystem yourself.
- **Checkpoint:** usable local UI over a RAM session. **Rollback:** reboot → iOS.

### Stage D — persistence / Omarchy A (do not attempt now)
Prerequisites before this could ever be reconsidered:
1. A safe, documented A4 NAND/FTL story (or a proven host-backed root over USB, e.g.
   NFS over the USB gadget, with no NAND writes).
2. Orchard/A4 boot integration (openiBoot or a new loader; Orchard installer assumes
   A5–A13 checkm8/pongo/m1n1).
3. Drivers brought up / reviewed (display, touch, Wi-Fi, PMU, storage) and
   memory-footprint measurements showing Labwc/Quickshell fits in 512 MB with software
   rendering.
4. A tested iOS 7.1.2 restore path that does not depend on unavailable signing.

Storage options summary:

| Option | Safe? | Holds Omarchy A? | Notes |
|---|---|---|---|
| RAM initramfs/squashfs | Yes (no NAND writes) | No (≈3.4 GB used root vs 512 MB RAM) | Good for tiny shell / Sxmo demo |
| Host-backed root over USB (NFS) | Risky-but-no-NAND (tethered) | Possibly, but RAM-bound | Needs stable USB gadget network |
| NAND repartition / loop install | **No** | Technically only | OpeniBoot A4 NAND warning; no FTL driver; would risk iOS/data |

## What would make Omarchy A on real iPhone 4 possible
- A4-openiBoot/Orchard boot integration and an A4-compatible install path.
- NAND/FTL or a supported external/network root, with write safety established.
- Display + input + Wi-Fi + PMU driver stack upstreamed/reviewed.
- A memory-slimmed Omarchy session (or a lighter compositor) tuned for 512 MB, software
  rendering, no zram-backed storage thrash.

Until then, the **local QEMU VM** in this project is the practical way to run the real
Omarchy A userspace, and the **qemu-ios A4 track** (`docs/research/qemu-ios-a4-linux-plan.md`
when available) is the practical way to develop A4 kernel/DTB work without touching the
phone.
