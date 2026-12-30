# Boot Flow & CPU Handoff

<div class="a4-meta-bar">
  <span><strong>Function:</strong> <code>ipad1_linux_reset()</code></span>
  <span><strong>Source:</strong> <code>qemu-ios/hw/arm/ipad1.c:727–856</code></span>
  <span><strong>Status:</strong> <span class="a4-st a4-st--ok">Verified</span></span>
</div>

Upstream `qemu-ios` only knows how to boot iOS images (`iboot=`, `bootrom=`, or `kboot=`). It expects an Apple flattened device tree inside a `K48KBOOT` container and sets `r0 = bootargs_pa` — completely incompatible with Linux's ARMv7 DT boot protocol. Our patch (`patches/qemu/ipad1-linux-loader.patch`) adds a fourth mutually exclusive path driven by QEMU's standard `-kernel`, `-dtb`, `-initrd`, and `-append` flags.

<div class="a4-diagram-plate">
  <img src="../../assets/diagrams/boot-handoff.svg" alt="Boot handoff sequence from ipad1_init through ipad1_linux_reset register state, zImage decompression, ttySAC0, and systemd" />
</div>

## Step-by-step execution

### 1. Machine guard in `ipad1_init()` (`ipad1.c:1476–1484`)

`s->linux_boot` is set when `machine->kernel_filename != NULL`. Exactly one of `-kernel`, `iboot=`, `bootrom=`, or `kboot=` may be supplied, and `-kernel` fails fast if `-dtb` is omitted. Existing iOS boot modes stay untouched.

### 2. Staging images in `ipad1_linux_reset()` (`ipad1.c:727–838`)

Because `ipad1_cpu_reset()` calls `ipad1_linux_reset(s, cs)` (`ipad1.c:855`), all artifacts are cleanly reloaded on reset — matching how `iboot` and `kboot` behave:

| Artifact | Staging address | Rule / guard |
|---|---|---|
| `zImage` | `0x42000000` (`DRAM + 32 MiB`) | Must be non-empty and end before `0x48000000`. |
| DTB | `0x48000000` (`DRAM + 128 MiB`) | Loaded via `load_device_tree()`; validated with `fdt_check_header()`. |
| `initrd` | `QEMU_ALIGN_DOWN(0x60000000 - size, 4096)` | Must leave `0x00200000` (2 MiB) clear above `0x48000000`. |

!!! warning "Subtle gap with huge initramfs images"
    `ipad1_linux_reset()` checks that the initrd stays above `dtb_load + 0x200000` (`0x48200000`), not that it avoids `simplefb` at `0x4F700000`. Our actual A4 initramfs archives are ~634 KiB (sitting near `0x5FF60000`), nowhere near the framebuffer — but a >260 MiB initrd would silently stomp it.

Before writing the DTB into guest RAM, the loader ensures `/chosen` exists, writes `bootargs` from `-append`, writes 32-bit `linux,initrd-start` and `linux,initrd-end` if an initrd was supplied, calls `fdt_pack(fdt)`, and checks that the packed blob fits before `initrd_start`.

### 3. ARMv7 DT entry contract

`cpu_reset(cs)` leaves Cortex-A8 in Supervisor (`SVC`) mode with IRQs and FIQs masked, ARM instruction state, MMU off, and D-cache off. `ipad1_linux_reset()` then loads:

```c
s->cpu->env.regs[0] = 0;
s->cpu->env.regs[1] = 0xffffffff;   /* DT boot: machine comes from compatible= */
s->cpu->env.regs[2] = dtb_load;     /* 0x48000000 */
cpu_set_pc(cs, kernel_load);        /* 0x42000000 */
```

Why `0x42000000` instead of `0x40008000`? Because Linux's `AUTO_ZRELADDR` decompresses the kernel `Image` to `DRAM + TEXT_OFFSET` (`0x40008000`). Keeping the compressed `zImage` 32 MiB up prevents the decompressor from having to relocate itself before inflating.

### 4. Kernel timings (actual runs)

Taken straight from `logs/a4-serial-1.log` (initramfs shell) and `logs/a4-omarchy-3.log` (full Omarchy rootfs):

| Timestamp | Event | Log source |
|---|---|---|
| `0.000000` | `earlycon: s5l0 at MMIO32 0x82500000` | `a4-serial-1.log:6` |
| `0.190000` | `Memory: 388404K/524288K available` (96 MiB CMA reserved) | `a4-serial-1.log:84` |
| `0.760000` | `clocksource: Switched to clocksource timer` | `a4-serial-1.log:116` |
| `2.910000` | `ttySAC0 at MMIO 0x82500000 (irq = 38) is a APPLE S5L` | `a4-serial-1.log:150` |
| `3.370000` | `simpledrm 1.0.0 for 4f700000.framebuffer` initialized | `a4-omarchy-3.log:153` |
| `4.300000` | `virtio_blk virtio0: [vda] 25165824 512-byte logical blocks (12.0 GiB)` | `a4-omarchy-3.log:159` |
| `5.420000` | `Run /init as init process` → BusyBox `~ #` | `a4-serial-1.log:209` |
| `26.610000` | `systemd[1]: Queued start job for default target Multi-User System.` | `a4-omarchy-3.log:199` |

Note the historical typo in older docs that called the loader `s5l8930_load_linux` — the real symbol in both `qemu-ios/hw/arm/ipad1.c` and `patches/qemu/ipad1-linux-loader.patch` is `ipad1_linux_reset`.
