# 03 · Boot the First A4 Linux Shell

<div class="a4-meta-bar">
  <span><strong>Previous:</strong> <a href="../02-build-qemu-and-kernel/">02 · Build QEMU &amp; Kernel</a></span>
  <span><strong>Status:</strong> <span class="a4-st a4-st--ok">Verified (M7)</span></span>
  <span><strong>Next:</strong> <a href="../04-boot-omarchy-rootfs/">04 · Boot Omarchy Rootfs</a></span>
</div>

Before touching a 12 GiB root filesystem or systemd, prove that Cortex-A8, the 4× PL192 VICs, the PMGR timer, and UART0 all agree on addresses and interrupts. That takes about five seconds with a 634 KiB static BusyBox initramfs.

## 1. Build the smoke initramfs (if absent)

```bash
./scripts/build-initramfs-a4.sh
```

This packs `kernel/initramfs-tools/bb/bin/busybox.static`, `/dev/console` (`c 5 1`), `/dev/null` (`c 1 3`), and a minimal `/init` script that mounts `proc`, `sysfs`, and `devtmpfs`, prints the DT model and cmdline, then hands over to `setsid cttyhack /bin/sh`.

## 2. Launch `-M iPhone-4`

Because `-monitor none` is passed by default, terminate an interactive session from another terminal or pass `--serial` to capture output to a file:

```bash
./scripts/run-a4.sh --serial logs/a4-serial-manual.log
```

Under the hood, `scripts/run-a4.sh` runs:

```bash
build-qemu-ios/qemu-system-arm \
  -M iPhone-4 \
  -kernel kernel/build-linux-a4/arch/arm/boot/zImage \
  -dtb kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb \
  -initrd kernel/initramfs-a4.cpio.gz \
  -append "earlycon=s5l,0x82500000 console=ttySAC0,115200 rdinit=/init panic=-1 loglevel=8 keep_bootcon" \
  -display none -monitor none -serial file:logs/a4-serial-manual.log
```

## 3. Expected output

<div class="a4-tty">
  <div class="a4-tty__bar">
    <span>Expected serial trace</span>
    <span class="a4-tty__src">logs/a4-serial-1.log</span>
  </div>
<pre><span class="t-dim">[    0.000000]</span> OF: fdt: Machine model: <span class="t-hi">Apple iPhone 4 (qemu-ios minimal)</span>
<span class="t-dim">[    0.000000]</span> earlycon: s5l0 at MMIO32 0x82500000 (options '')
<span class="t-dim">[    0.760000]</span> clocksource: Switched to clocksource timer
<span class="t-dim">[    2.910000]</span> 82500000.serial: ttySAC0 at MMIO 0x82500000 (irq = 38, base_baud = 0) is a APPLE S5L
<span class="t-dim">[    2.920000]</span> printk: legacy console <span class="t-ok">[ttySAC0] enabled</span>
<span class="t-dim">[    5.420000]</span> Run /init as init process
<span class="t-ok">[a4-initramfs]</span> cmdline: earlycon=s5l,0x82500000 console=ttySAC0,115200 rdinit=/init panic=-1 loglevel=8 keep_bootcon
<span class="t-hi">~ #</span></pre>
</div>

Notice `uart: failed to enable baudclk` appears around `2.91s` — that is normal because the minimal DTS supplies only fixed `osc24M` with no PMGR clock controller driver.

If the serial log stays blank, check [Troubleshooting](../development/TROUBLESHOOTING.md).

Next: [04 · Boot Omarchy Rootfs](04-boot-omarchy-rootfs.md).
