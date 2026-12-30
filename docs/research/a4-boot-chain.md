# A4 (S5L8930, iPhone 4 n90ap) boot-chain / Linux feasibility (research only, 2026-12-30)

## 1) Boot ROM / exploits (Bootrom 574.4, "SecureROM for s5l8930xsi", A4/iPad1/iPhone4/iPT4/AppleTV2)
| Exploit | Applies to A4? | Evidence / why |
|---|---|---|
| **limera1n** (geohot, disclosed 2010-10-09) | **Yes** | Public bootrom+iBoot exploit for iPhone 3GS + all A4 (S5L8930); vulnerable Bootrom 359.3–574.4, fixed 838.3. Last A4-vulnerable device released: iPhone4 iPhone3,2. (TheAppleWiki: `Limera1n_(exploit)`, `Bootrom_574.4`, `S5L8930`) |
| **SHAtter** (posixninja/pod2g, 2010) | **Yes (A4-only)** | A4/S5L8930 SecureROM IMG3-signing/heap overflow vuln; never publicly released (limera1n came first). Implementation exists in `axi0mX/ipwndfu` (per wiki). (TheAppleWiki: `SHAtter`) |
| **checkm8** (axi0mX, 2019-09-27, CVE-2019-8900) | **No** | Targets A5–A11, S1P–S3, S5L8747, T2 (Bootrom ?–3401.0.0.1.16; fixed 3865.0.0.4.7). A4 is CPID 0x8930/Bootrom 574.4, a *different/older* SecureROM generation outside supported range; checkm8 USB-DFU UAF/leak + heap grooming path not applicable as published. (TheAppleWiki: `checkm8`) |
| Newer public A4 bootrom exploit (2024-2026 search) | **None found** | 2024–2026 projects still use limera1n (atoll-os, postmarketOS/Nura docs). Confidence: medium (absence evidence). |

**limera1n mechanics:** triggered in **SecureROM DFU** while waiting for iBSS/DFU image (`usb_control_msg 0x21,1` upload; crafted chunks/payload/fake data; status/reset/reconnect). PoC shows 8930 constants (`payload_address=0x8402B001`). Result: **pwned DFU** = unsigned code exec in SecureROM context, so next-image signature checks can be bypassed in RAM. (TheAppleWiki PoC; axleos iPhone4 Part 1/2, 2023-10-02).

## 2) n90ap iOS 7.1.2 (11D257) chain / pwned loading
- **Normal:** SecureROM(574.4) -> LLB -> iBoot -> kernelcache -> iOS. **DFU restore:** SecureROM accepts iBSS (iBoot Single Stage/iBootStage1) -> iBSS loads iBEC -> restore ramdisk. (TheAppleWiki S5L8930/DFU_Mode/iBSS/IMG3).
- **IMG3/keys:** IMG3 has DATA+KBAG; KBAG IV/key are GID-encrypted, image signature-checked (SHSH/CERT/ECID). Public iPhone3,1 iOS 7.1.2 (11D257) iBSS/iBEC/DeviceTree/kernelcache keys are publicly listed (TheAppleWiki ecosystem; Orchard #927 cites same). Confidence: high mechanism, medium exact URL (fetch failed).
- **Pwned loading:** physical DFU -> limera1n -> send crafted/patched image. Tooling: `archeYR/syringe` `loadibec` (GPL-3.0; greenpois0n lineage) + `archeYR/OiBC`; postmarketOS/Nura: extract `iBSS.n90ap.RELEASE.dfu` from IPSW then `./loadibec iphone_4_openiboot.bin`. atoll-os automates `DFU -> limera1n -> openiBoot -> upload -> jump`.
- **Jailbreak/Apple signing:** **No jailbreak/install required** (DFU is bootrom mode). **No Apple signing for pwned-DFU execution** (sig checks bypassed in RAM). Stock IMG3s still need decryptable/valid form for chosen loader (public keys/GID-on-device/patched). Confidence: high.

## 3) Linux-on-iPhone-4 history / current state
- **openiBoot:** iDroid-Project/openiBoot supports iPhone4 but warns *"DO NOT attempt NAND write functions in A4 version"* (restore/permanent NAND damage). Forks: `archeYR/openiBoot` (used by guides), `tuckerwales/openiBoot` (v0.3, 2026-03-26), `FreeiBoot/FreeiBoot`.
- **Kernel:** `archeYR/linux` `apple-n90` (6.17-rc1 base per #927): mach-s5l8930, s5l8930 clocksource, s5l8702 USB PHY, dwc2, `s5l8930.dtsi`/`s5l8930-apple-n90.dts`; #927 reports framebuffer+USB work, UART untested (self-report).
- **2024–2026:** `atoll-os/iphone4-linux` (2026-12-19, 4 commits, GPL-2.0 kernel parts; AI-code disclaimer) reports real N90AP: limera1n+openiBoot boot, SGX535 DRM/KMS (Sway pixman)+fb, touchscreen (N1, IPSW firmware), BCM4329 Wi-Fi (IPSW firmware), buttons/PMU/accel, Sxmo RAM squashfs, USB-net shell; WIP battery/cpuidle. Also `kpoxo6op/iphone4-linux`, postmarketOS `apple-n90` (mainline=no, tethered DFU every boot), Nura Wiki.
- **Confidence:** tethered RAM boot to shell **medium-high**; display/touch/Wi-Fi/USB/buttons **medium** (project reports); NAND install/permanent boot/modem/camera/audio/daily-driver **unsupported/unproven**.

## 4) OrchardLinux #927 / what doesn't transfer to A4
- **Issue:** `OrchardLinux/orchard#927` ("Scope check: A4 S5L8930 iPhone 4 n90ap — RAM boot first?", Rocketkid300, 2026-12-16, open, no replies at fetch). Proposes RAM-only serial shell; explicitly states local offline staging not booted on hardware.
- **Orchard stack (A5+):** `routes.toml` uses `boot.ibss` (gaster/usbliter8 patched iBSS+iBEC -> m1n1/Cascadia), entered via Pico checkm8 or kDFU on 32-bit A5–A6X; `palera1n`/`checkra1n` are checkm8-family. No `chips/s5l8930`, no `devices/n90`, armv7 DTs only s5l8940x–s5l8955x.
- **Not transferable:** checkm8/palera1n/checkra1n/PongoOS/checkm8-pongo/m1n1 A5+ assumptions don't apply; A4 needs limera1n/SHAtter entry. Must build: A4 pwn entry, IMG3/KBAG image form, loader handoff (openiBoot/ATAG vs patched iBSS/iBEC->m1n1 bootx), DT/defconfig integration, m1n1 A4 timer/WDT/ADT quirks (open in #927).

## 5) Safe future path (high-level, NOT now) + risks
1. **Prep/backup:** backup data; confirm stock iOS 7.1.2 restore; record ECID/board; good USB-A cable.
2. **Artifacts:** pinned sources (archeYR/openiBoot+syringe, archeYR/linux apple-n90/atoll-os patches); extract iBSS/touch/Wi-Fi firmware from your IPSW only.
3. **RAM-only test:** physical DFU (working buttons) -> limera1n -> loadibec openiBoot -> boot zImage+DTB+initramfs over USB; **no NOR/NAND writes/install**.
4. **Validate:** USB/serial shell, dmesg, read-only checks; record versions.
5. **Recovery:** power-cycle/DFU restore to stock iOS.

**Risks:** tethered every cold boot (no permanent A4 SW bootrom patch); corrupted-LLB DFU-loop trick forces restore; A4 openiBoot NAND writes dangerous (brick/permanent NAND damage); bad image -> DFU/restore; old battery/USB instability; no secure boot; data loss on restore; don't touch baseband/NOR; firmware provenance. Confidence: high.

**Sources:** TheAppleWiki: Limera1n_(exploit), SHAtter, Checkm8_Exploit, Bootrom_574.4, S5L8930, DFU_Mode, IBSS, IMG3_File_Format, KBAG. Repos: atoll-os/iphone4-linux (2026-12-19), archeYR/linux@apple-n90, archeYR/openiBoot, archeYR/syringe, iDroid-Project/openiBoot, OrchardLinux/orchard#927 (2026-12-16). Guides: postmarketOS wiki Apple_iPhone_4, wiki.nura.eco OpeniBoot/iPhone_4, axleos.com exploiting-iPhone-4 parts 1-2 (2023-10-02).
