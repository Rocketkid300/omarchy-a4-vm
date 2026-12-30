# QEMU ARM config to approximate Apple A4 (S5L8930) for Arch Linux ARM armv7h + Labwc

## 1) Machine + CPU (best fit)

**Target:** Apple A4 (S5L8930) = 1x ARMv7-A Cortex-A8, VFPv3+NEON, no VE, 512MB, 32-bit.

| Option | CPU fidelity | Linux/virtio/graphics | Verdict | Confidence |
|---|---|---|---|---|
| `qemu-system-arm -M virt,highmem=off,gic-version=2,secure=off,virtualization=off -cpu cortex-a7 -smp 1 -m 512M` | Close, not exact: A7 is ARMv7-A (MP/LPAE/VFPv4-capable model) vs A8 (in-order, VFPv3, no LPAE/VE/MP). virt defaults secure/virt off. | Best modern path: PCIe/virtio, auto-DTB, virtio-gpu-pci. | **Recommended (practical)** | High |
| `-M virt ... -cpu cortex-a8` | Exact name | **Unsupported**. virt valid TCG 32-bit CPUs: `cortex-a7`,`cortex-a15`,`max`/`max-v8` only; docs same. | Reject | High |
| `-M vexpress-a9 -cpu cortex-a9 -smp 1 -m 512M` | Near (A9!=A8). CPU restricted to cortex-a9 (`hw/arm/vexpress.c` valid_cpu_types). | 4 virtio-mmio transports, PL011/SD/LAN9118/PL111; QEMU edits DTB for virtio-mmio. No virtio-gpu-pci path. | Fallback | Med-High |
| `-M realview-pb-a8 -m 512M` (default cortex-a8) | **Exact CPU**. | Old board (PL110/PCI, no virtio-mmio); kernel quirks (`CONFIG_REALVIEW_HIGH_PHYS_OFFSET`, 512M). No virtio-gpu. | A8 fidelity only | Med |

**Evidence:** virt CPU allowlist & machine props: QEMU `hw/arm/virt.c` (`virt_get_valid_cpu_types` returns `cortex-a7/cortex-a15/max[-v8]` for TCG; default `cortex-a15`; props `virtualization/secure/highmem/gic-version`). virt docs list supported CPUs (no cortex-a8) and recommend `virtio-gpu-pci` for graphics (KVM note irrelevant here) https://www.qemu.org/docs/master/system/arm/virt.html. Mailing-list confirms rejection: `qemu-system-aarch64 -M virt -cpu cortex-a8` -> "CPU type cortex-a8-arm-cpu not supported" (same class of check) https://lists.gnu.org/archive/html/qemu-devel/2023-12/msg00378.html. vexpress has 4 virtio-mmio transports and DTB auto-edit; defaults no TZ/virt ext https://www.qemu.org/docs/master/system/arm/vexpress.html. realview-pb-a8 is Cortex-A8, 512M/PHYS_OFFSET caveat https://www.qemu.org/docs/master/system/arm/realview.html. vexpress-a9 CPU restricted to cortex-a9 (source reference): https://github.com/qemu/qemu/blob/master/hw/arm/vexpress.c.

## 2) Recommended devices (practical `-M virt`)

```sh
qemu-system-arm \
  -M virt,highmem=off,gic-version=2,secure=off,virtualization=off \
  -cpu cortex-a7 -smp 1 -m 512M \
  -kernel zImage -initrd initramfs-linux.img \
  -append "root=/dev/vda2 rw console=ttyAMA0,115200 earlycon loglevel=4" \
  -drive if=none,file=disk.qcow2,format=qcow2,id=hd0 -device virtio-blk-pci,drive=hd0 \
  -netdev user,id=net0 -device virtio-net-pci,netdev=net0 \
  -device virtio-gpu-pci,edid=on,xres=1280,yres=720 \
  -display gtk,gl=off \
  -device virtio-tablet-pci -device virtio-keyboard-pci \
  -device virtio-rng-pci \
  -serial mon:stdio
```

- **Display:** `virtio-gpu-pci` (virt-doc recommended). 2D backend, no virgl. `edid=on,xres=...,yres=...` mode hint (version-dependent). Host: `-display gtk,gl=off` or `sdl,gl=off` (no host GL). *High.*
- **Input:** `virtio-tablet-pci` (absolute pointer, best) + `virtio-keyboard-pci`; mouse/USB HID alternatives fine but heavier. *High.*
- **Storage:** `virtio-blk-pci` (simple) or `virtio-scsi-pci`+`scsi-hd`. qcow2 for snapshots, raw for speed. *High.*
- **Net/RNG/balloon/sound:** `virtio-net-pci`, `virtio-rng-pci`; skip balloon on 512MB; omit sound (virtio-snd-pci optional). *Med-High.*
- **Console:** PL011 -> `ttyAMA0`, `-serial mon:stdio`. *High.*
- **MMIO vs PCI:** virt has 32 virtio-mmio transports + PCIe. Prefer `*-pci` for uniformity; `virtio-gpu-device` (MMIO) on virt hit Linux 6.12 `VIRTIO_F_VERSION_1` probe issues requiring kernel patches (QEMU 11 case) https://github.com/mavstuff/linux-6-arm-qemu-patches, so PCI avoids that with stock kernels. *High (issue), Med (general).*

**32-bit/512MB:** `highmem=off` keeps MMIO/PCI simple and avoids non-LPAE-kernel/PCI-highmem pitfalls (virt docs; cortex-a7 advertises LPAE). 512MB @0x40000000 is safe. *High.*

## 3) Guest graphics (wlroots/Labwc, no host virgl)

- QEMU: `virtio-gpu-pci` 2D (no `virgl=on/blob=on`). Guest needs `CONFIG_DRM_VIRTIO_GPU` (virtio-gpu docs). *High.*
- virtio-gpu 2D exposes DRM/KMS dumb buffers; no 3D. Use wlroots pixman: `WLR_RENDERER=pixman WLR_NO_HARDWARE_CURSORS=1`; optionally `WLR_RENDERER_ALLOW_SOFTWARE=1` (wlroots-version dependent). *Med.*
- For GL clients: `LIBGL_ALWAYS_SOFTWARE=1` (llvmpipe); `GALLIUM_DRIVER=llvmpipe` if needed. No virgl/venus needed (`virtio-gpu-gl`/hostmem/blob are different path). *High/Med.*
- Host display: `-display gtk,gl=off` or `sdl,gl=off`. *High.*

## 4) Boot

- `-kernel zImage -initrd <initramfs> -append "..."`: QEMU `virt` auto-generates DTB and passes it (ARM boot protocol; DTB in `r2`/`x0` per mode). No `-dtb` needed. *High (virt docs).* 
- `vexpress-a9`: provide `-dtb vexpress-v2p-ca9.dtb`; QEMU edits it for virtio-mmio. *High (vexpress docs).* 
- Kernel: Arch Linux ARM armv7 (`linux-armv7`) zImage+initramfs; root on `/dev/vdaN`. Need `CONFIG_VIRTIO_PCI,BLK,NET,DRM_VIRTIO_GPU,DEVTMPFS`.

## 5) Input
`virtio-tablet-pci` = absolute pointer (no grab), preferred; mouse/touch not required.

## 6) Not emulated vs real A4

- **SoC/boot chain:** no S5L8930, SecureROM/DFU/iBoot/IMG3/Apple DT, Apple PMGR/timers/USB/NOR-NAND/display/ISP. Generic virt (GICv2, PL011, virtio, PCIe ECAM, RAM @0x40000000). *High.*
- **CPU:** A7 != A8 (pipeline/cache/timing; A7 model exposes MP/LPAE/VE/VFPv4-class vs A8 VFPv3/no-LPAE/no-VE). TCG not cycle-accurate. *High.*
- **GPU:** no PowerVR SGX535; virtio-gpu 2D + guest software rendering only. *High.*

## Sources
- QEMU virt board: https://www.qemu.org/docs/master/system/arm/virt.html
- QEMU vexpress: https://www.qemu.org/docs/master/system/arm/vexpress.html
- QEMU realview: https://www.qemu.org/docs/master/system/arm/realview.html
- QEMU virtio-gpu: https://www.qemu.org/docs/master/system/devices/virtio/virtio-gpu.html
- virt.c CPU allowlist / highmem logic: https://gitlab.com/qemu-project/qemu/-/raw/master/hw/arm/virt.c
- virt rejects cortex-a8 (mailing list): https://lists.gnu.org/archive/html/qemu-devel/2023-12/msg00378.html
- vexpress-a9 CPU restriction (source): https://github.com/qemu/qemu/blob/master/hw/arm/vexpress.c
- Linux 6.12 arm virt virtio-mmio VERSION_1 probe issue (context): https://github.com/mavstuff/linux-6-arm-qemu-patches
