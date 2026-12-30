# iPhone 4 (iPhone3,1 / n90ap / S5L8930 / 512 MB) — OrchardLinux Omarchy A feasibility & roadmap

**Status:** research-only (no hardware actions performed).  
**Target asked about:** OrchardLinux Omarchy A (Arch Linux ARM **armv7h** + Labwc/Quickshell desktop, published root image `dev-20261230.1507`) on a real iPhone 4 GSM (16 GB NAND, ~3.8 GB free on iOS 7.1.2).  
**Sources inspected (read-only):** `archeYR/openiBoot` (README, A4 plat, `actions.c`), `archeYR/linux` branch `apple-n90` (DTS/defconfig/mach/Kconfig, recent commits), `atoll-os/iphone4-linux` (README, boot script, DTS, patches list, touch/wifi docs), `OrchardLinux/orchard` README/compat model, `OrchardLinux/omarchy-a` README. No images downloaded; no device touched.

## 1) Feasibility verdict (by stage)

| Stage | Verdict | Why (evidence) |
|---|---|---|
| (a) Boot openiBoot to menu/console | **Plausible, but tethered/risky to "install"** | `archeYR/openiBoot` supports `PLATFORM=IPHONE4` (`plat-a4/iPhone4G.SConscript`, `MACH_ID=3563`, `CONFIG_IPHONE_4`, RAM 0x40000000-0x60000000). It builds an `iphone_4_openiboot.bin` (Makefile) and can be loaded via syringe/`loadibec` over DFU (atoll-os `tools/boot-linux.sh` does exactly this: `loadibec ref/openiboot-archeyr.bin`, waits for USB `0525:1280`, uses OiBC console). **But** openiBoot README carries an explicit A4 NAND warning: "DO NOT ATTEMPT TO RUN NAND WRITE FUNCTIONS IN THE A4 VERSION..." so persistent NAND install of openiBoot on A4 is *not* safe/stable. DFU/limera1n-tethered boot is the realistic mode. |
| (b) Boot mainline-ish `apple-n90` kernel to serial shell | **Plausible (already demonstrated by atoll-os path), with caveats** | `archeYR/linux@apple-n90` contains A4 support (`arch/arm/mach-s5l8930`, `s5l8930_defconfig`, `samsung/s5l8930.dtsi` + `s5l8930-apple-n90.dts`, commits "Initial support for iPhone 4 and iPad" / "Add kernel config for S5L8930", 2025-08-16). DTS/defconfig show: Cortex-A8, PL192 VIC, Apple UART (`CONFIG_SERIAL_SAMSUNG_CONSOLE=y`), S5L8930 timer, 512 MB RAM, simplefb/DRM sysfb+simpledrm+fbcon, DWC2 USB peripheral (`dr_mode=peripheral`), ramoops. atoll-os boots a built-in-initramfs zImage via openiBoot console (`!zImage@0x04000000`, DTB@0x0f000000, stub@0x0d000000, `go 0x0d000000`) and gets a TCP shell over USB ethernet gadget (10.0.0.2:2323). Requires limera1n DFU entry (syringe) + working openiBoot + correct load addresses/stub. |
| (c) Usable Linux userspace with display/input | **Partially demonstrated (Sxmo-on-RAM proof), not "stock" apple-n90** | atoll-os reports working DRM/KMS on SGX535 (Sway/pixman), framebuffer fallback, N1 touch (Z2, firmware from own IPSW), BCM4329 Wi-Fi (SDIO, firmware from own IPSW), buttons/PMU/backlight/battery/USB power, accelerometer; Sxmo runs from a RAM squashfs. This is **not** vanilla `archeYR/linux apple-n90`: it needs extra patches (`kernel-a4-i2c/sdio/spi/gpio`, `kernel-touch-n90`, `kernel-brcmfmac-bcm4329`, `kernel-sgx535-2d` etc.), a custom DTS (`kernel/n90.dts`), a kernel fragment, firmware extracted from the user's IPSW, and a custom initramfs/userspace. atoll-os itself states "work in progress" and "no independent human review". |
| (d) Full Omarchy A desktop (Arch ARM armv7h + Labwc/Quickshell) | **Not realistic on iPhone 4 today (high confidence "no", as-is)** | Omarchy A targets "the whole Apple A-series platform: A5 to A13" (omarchy-a README) and its install/boot flow is Orchard's A5-A13 stack (DFU -> checkm8/pongo/m1n1 path per Orchard docs/README; "m1n1 reads boot entries...", "pongo", "board/platform"). iPhone 4 is A4/S5L8930 (limera1n, not checkm8; openiBoot, not pongo/m1n1) — outside Orchard's supported boot model. The published Omarchy A root image is a ~12 GB Arch armv7h root (~3.4 GB used, ~3.1M inodes per user-supplied image facts) meant for a full desktop; 512 MB RAM + software-rendered Labwc/Quickshell is extremely tight (swap on slow/absent storage makes it worse). Missing A4 kernel drivers (see §4) mean no reliable display/input/power/storage stack equivalent to Orchard's A5+ devices. |
| (e) Persistent install | **Not advisable / not supported by a safe A4 path** | Two blockers: (1) openiBoot warns against A4 NAND write functions (risk of forced restore / permanent NAND block damage). (2) No A4 NAND/FTL driver in the apple-n90/atoll kernel path (no MTD/NAND in defconfig; Orchard's storage model is for A5+). A "persistent" install would mean repartitioning the 16 GB NAND (shared with iOS 7.1.2) — high brick/data-loss risk on A4. Realistic persistence today is "keep iOS intact, boot Linux tethered into RAM" or use an external/host-backed root (see §3). |

## 2) Step-by-step roadmap (safe ordering, no-flash-first)

> Principle: **never write NAND on A4**; prefer tethered DFU boots; keep a verified iOS 7.1.2 restore path ready before any experiment. Nothing below is risk-free.

### Stage 0 — Prerequisites / safety baseline (do this before touching the phone)
1. **Hardware/host:** iPhone 4 GSM (iPhone3,1/n90ap), known-good USB cable (Apple USB-C↔Lightning not the issue here but use a reliable cable; A4 is 30-pin), a Linux host with USB, `arm-none-eabi-*` toolchain, python3, libusb/readline etc. (openiBoot build deps per README: make/scons/libssl/libpng/libcurl/libusb/libreadline/pthread; AUR `xpwn-nyuszika7h-git` noted by openiBoot README for img3; `arm-linux-gnueabihf-gcc` also noted).
2. **Back up user data** from iOS 7.1.2 (photos/contacts). Assume any bootloader/NAND experiment can force a restore.
3. **Prepare restore path (rollback plan) BEFORE experiments:**
   - Know DFU entry: Power+Home ~10 s (screen black), release Power, hold Home ~10 s more (atoll-os README). DFU is a bootrom mode — it survives bad iOS/kernel/openiBoot RAM boots.
   - Have a restore method ready: iTunes on a compatible OS, or `idevicerestore`/futurerestore-family tooling as appropriate. **Honest caveat:** Apple no longer signs iOS 7.1.2 for iPhone3,1 in general; restoring to *unsigned* 7.1.2 may require previously saved SHSH/APTicket blobs and compatible tooling. If you do not have blobs, a "restore to 7.1.2" is not guaranteed — you may only be able to restore to whatever Apple/your blobs allow. Do not start if data loss or losing 7.1.2 is unacceptable.
   - **Recovery:** if a RAM-only Linux boot hangs, force reboot (hold Power+Home until Apple logo). If stuck in DFU, use restore tool. Do not run openiBoot NAND write commands on A4.
4. **Get sources/firmware legally:** clone `archeYR/openiBoot`, `archeYR/syringe`, `archeYR/linux` (`apple-n90`), `atoll-os/iphone4-linux`. Obtain *your own* `iPhone3,1_7.1.2_11D257_Restore.ipsw` to extract Apple firmware (iBSS, Wi-Fi NVRAM/bin, touch Z2 firmware) via `atoll-os/iphone4-linux/firmware/extract-firmware.py` (Apple firmware is not redistributable).

**Checkpoint:** you can enter/exit DFU and you have a tested restore plan. **Rollback:** DFU restore.

### Stage A — openiBoot console (tethered, no NAND write)
1. Build openiBoot for iPhone 4 (reference): `CROSS=arm-linux-gnueabihf- PLATFORM=IPHONE4 make -j$(nproc)` (per openiBoot README; produces `iphone_4_openiboot.bin`).
2. Build syringe `loadibec`/limera1n payloads per `atoll-os/tools/build-syringe-payloads.sh` / syringe instructions.
3. Put phone in DFU; run `loadibec` to upload openiBoot (atoll-os `boot-linux.sh`: `syringe/utilities/loadibec .../openiboot-archeyr.bin`). Wait for USB `0525:1280`.
4. Connect with OiBC (`oibc`) and confirm console responds (atoll-os probes with `echo oibready`, waits for `ACM: Done`).

**Checkpoint:** openiBoot banner/console reachable over USB; no NAND commands issued.  
**Rollback:** unplug/reboot phone (Power+Home) -> back to iOS/DFU. Nothing persisted.

### Stage B — boot apple-n90 kernel to a shell (RAM-only)
1. Build kernel from `archeYR/linux` branch `apple-n90`: `s5l8930_defconfig`, build `zImage` (+ DTB `samsung/s5l8930-apple-n90.dtb`) with ARM cross compiler (e.g. `ARCH=arm CROSS_COMPILE=arm-none-eabi- make ... zImage dtbs`). atoll-os uses clang/arm-none-eabi and a builtin initramfs; baseline defconfig sets `CMDLINE="console=tty0"`, `CMDLINE_EXTEND=y`, VT/FB/simpledrm, USB DWC2 peripheral/gadget.
2. Prepare a tiny initramfs (busybox/static) with `/init` that mounts proc/sys/devtmpfs and spawns a shell on `tty0`/`ttySAC*` as available. Keep it small (512 MB RAM).
3. **Boot method option B1 (openiBoot linux command / ATAGS):** place kernel/initrd where openiBoot can read them and use its menu/commands (`kernel`, `initrd`, `boot` / menu.lst). openiBoot `actions.c` loads files via `script_load_file`, sets ATAGS at phys 0x100, copies initrd to `RAMStart+0x08000000` (0x48000000 on A4), jumps to kernel. `menu.lst` format is documented in README (hd0,1 HFS+ paths). *Risk:* reading from HFS+ is fine; do **not** use `install`/nand-write features.
4. **Boot method option B2 (atoll-os proven tethered flow):** upload raw images over OiBC and `go` to a small ARM stub that sets `r0=0,r1=0,r2=DTB` and jumps to zImage (atoll-os `tools/boot-linux.sh` / `tools/stub.S`). Proven load addresses: zImage `0x04000000`, DTB `0x0f000000`, stub `0x0d000000`. Rationale (from script): zImage must not be too high (decompressor rounds PC down to 128 MiB for PHYS_OFFSET; too high loses RAM); initramfs built into zImage.
5. For interactive debug, prefer USB gadget ethernet shell (atoll-os pattern: kernel `ip=` on `usb0`, userspace serves TCP shell on 2323) because on-device serial console requires UART hardware access.

**Checkpoint:** `uname -a` shows Linux on ARM; dmesg reachable; you can reboot cleanly.  
**Rollback:** hard reboot; no disk changes.

### Stage C — usable display/input (atoll-os-style, still RAM-only)
1. Start from atoll-os kernel patches + `kernel/n90.dts` + fragment, not vanilla apple-n90, to gain GPIO/I2C/SPI/SDHCI/PMU/backlight/battery/accel/touch/Wi-Fi/SGX-2D patches.
2. Extract firmware from your own IPSW (`firmware/extract-firmware.py`): Wi-Fi `brcm/brcmfmac4329-sdio.{bin,txt}` + MAC, touch `apple/n90-z2.bin`, iBSS.
3. Build Sxmo squashfs (`sxmo/build-rootfs.sh`) and deploy over the running USB-net shell (`sxmo/sxmo-up.sh`). Keep it RAM-only.
4. Validate: display (simplefb/DRM path), touch, buttons, Wi-Fi, power/battery reporting.

**Checkpoint:** usable local UI over RAM session.  
**Rollback:** reboot -> iOS unchanged.

### Stage D/E — (NOT recommended now) toward "Omarchy A" / persistence
- **Do not attempt** to flash Omarchy A root image to iPhone 4 NAND. There is no supported A4 install/boot/storage path in Orchard, and A4 openiBoot NAND writes are explicitly warned unsafe.
- Only reconsider persistence after: (1) a safe A4 storage driver/strategy exists, (2) NAND write safety is resolved, (3) a non-NAND boot+root path (e.g. USB/NFS) is proven, (4) memory footprint is measured viable on 512 MB.

## 3) Storage / rootfs strategy options (honest)

| Option | How | Pros | Cons / risks |
|---|---|---|---|
| **RAM-only initramfs (+ squashfs in RAM)** | Built-in initramfs (atoll-os model) or openiBoot-loaded initrd to 0x48000000. | No NAND writes; fully reversible (reboot returns to iOS); matches atoll-os proven flow. | Everything lost on reboot; 512 MB RAM minus kernel/DTB/fb/reserved-memory leaves very little for a real desktop (Omarchy root is ~3.4 GB used / 12 GB image — impossible to hold in RAM). Sxmo-minimal is feasible; Omarchy A is not. |
| **NAND repartition / install alongside iOS** | Shrink HFS/iOS, add ext4/F2FS partition, install bootloader+root. | "Real" persistence. | **Effectively disallowed by current A4 reality:** openiBoot README explicitly warns A4 NAND WRITE functions may force restore / permanent NAND block damage. No mature A4 NAND/FTL Linux driver in apple-n90/atoll path. iOS 7.1.2 partitioning is delicate (16 GB total, only ~3.8 GB free). High brick/data-loss risk. **Do not do.** |
| **Loop file on existing iOS HFS+ (read via openiBoot)** | Keep a rootfs image/file on the iOS partition, load via openiBoot HFS support. | No repartition. | Still relies on NAND *reads* (less risky than writes) but any accidental write/tool misuse is dangerous per A4 warning; openiBoot HFS is legacy; writeback/journaling concerns; performance poor; Omarchy image won't fit in ~3.8 GB free. |
| **USB gadget / host-backed root (NFS over USB ethernet, or USB mass-storage-backed block)** | Boot kernel+tiny initramfs, then mount root over USB ethernet (NFS) or expose/consume block over USB. | No on-device NAND writes; can host a large Arch root on the PC; easy iteration. | Requires host tether; USB/gadget stability must work (atoll-os uses DWC2 peripheral + USB ethernet shell); needs kernel/userspace support (nfsroot, network config). Latency/throughput limited; still RAM pressure for desktop. |
| **External SD** | N/A | N/A | iPhone 4 has no SD slot. |
| **USB mass storage on the phone (gadget) hosting a disk image** | Make phone appear as device / or mount network block. | avoids NAND. | complex; not demonstrated in this stack. |

**Bottom line on storage:** safest viable option is **RAM-only** for experiments; **host-backed root over USB** is the only semi-practical way to give a large userspace without NAND writes (but it is still not "install Omarchy on the iPhone").

## 4) Missing drivers / patches needed for an Omarchy A desktop (and status)

| Area | Vanilla `archeYR/linux apple-n90` | atoll-os claim/status | Needed for Omarchy A desktop |
|---|---|---|---|
| Boot / DT / basic SoC | Present (S5L8930 mach, VIC, timer, UART, DTS n90) | Same base + custom DTS | OK as base |
| Display | `simple-framebuffer` only (relies on bootloader-initialized FB at 0x0f700000 per DTS) | Claims DRM/KMS on SGX535 + fb fallback (`kernel-sgx535-2d.patch`, DRM/pixman path) | Need real display path; SGX535 accel is patchwork/unreviewed |
| Touch | None | `apple_z2` N1 touch (SPI), needs IPSW firmware; patch + polled/ATN handling notes | Required for touch desktop |
| Wi-Fi | None | BCM4329 SDIO via brcmfmac (`kernel-a4-sdio.patch`, `kernel-brcmfmac-bcm4329.patch`), needs IPSW firmware/MAC | Required for usable system updates/network |
| Buttons | None | GPIO keys polled (DTS) | Useful |
| PMU / battery / backlight / USB power | None | Apple A4 PMU, backlight, ADC, battery, power (I2C/PMU patches; DTS nodes) | Important for mobile usability |
| I2C/SPI/SDIO/GPIO | Not in baseline DTS/defconfig as full platform support | Added via patches + DTS | Core prerequisites |
| NAND / FTL (Apple H2FMI/FTL) | Not present (`# CONFIG_MTD is not set`) | Not claimed | **Blocker for on-device persistent install** |
| Audio / modem / baseband / camera / sensors-full | Not present | Accel/gyro/magnetometer nodes exist; audio/camera/modem not the target | Not required for desktop proof, but "phone" features absent |
| GPU 3D / accel userspace | None | SGX535 2D console claim; 3D not a supported modern stack | Quickshell/Labwc on GLES/llvmpipe would be heavy; no robust GPU stack |
| Power management / cpuidle / suspend | Minimal | "work in progress" per atoll-os | Affects thermals/battery life |
| USB gadget (ethernet) | DWC2 peripheral + g_ether/rndis configured; DTS uses `apple,s5l87xx-usb` compatible while tree has DWC2 but no obvious apple binding — needs verification | Used in practice by atoll-os boot flow | Needed for tethered shell/root-over-network |

**Maintenance reality:** `archeYR/linux apple-n90` is a small hobby branch (2 custom commits on top of ~6.17-rc base, Aug 2025). `atoll-os/iphone4-linux` is an active-looking experiment but self-describes as mostly AI-written and not independently reviewed; its "working" claims should be treated as *reported/demoed by author*, not upstream-validated. Orchard/Omarchy A targets A5-A13 only.

## 5) Bottom line (realistic, ordered)

**Realistically achievable today (in order):**
1. **Tethered openiBoot console** via DFU + limera1n/syringe (no NAND writes). This is the safe entry point.
2. **Tethered Linux boot to RAM shell** on iPhone 4 using archeYR openiBoot + archeYR/atoll kernel path (built-in initramfs, USB ethernet shell). This is the proven demo shape.
3. **Tethered usable Sxmo-ish demo** (display/touch/Wi-Fi/buttons/PMU) *if* you use atoll-os's patched kernel/DTS/firmware/userspace and accept "experimental/unreviewed" status. RAM-only.

**Requires new/serious work (not "just install"):**
- A safe A4 NAND storage story (driver + bootloader NAND-write safety) for any on-device persistence.
- A non-Orchard boot/install path for A4 (Orchard assumes A5-A13/checkm8/pongo/m1n1).
- Memory-fit work: Omarchy A (Arch armv7h + Labwc/Quickshell) is far heavier than a RAM Sxmo demo; 512 MB RAM is a hard constraint. Expect heavy swap/oom without major slimming.
- Driver hardening/upstreaming/review (SGX, touch, Wi-Fi, PMU, USB) beyond AI-assisted demo patches.

**Not advisable / do not claim possible now:**
- Installing the Omarchy A 12 GB desktop image onto iPhone 4 NAND.
- Using openiBoot A4 NAND-write/install functions.
- Expecting Orchard's normal `install.sh` / `orchard launch` flow to work on A4.
- Any promise of "risk-free" restore to iOS 7.1.2 (depends on blobs/signing/tooling).

**Recommended safe next action (if ever attempted):** reproduce atoll-os's *tethered, RAM-only* boot on a disposable/test setup with a confirmed restore plan; stop there. Treat full Omarchy A on iPhone 4 as a research porting project, not an install task.
