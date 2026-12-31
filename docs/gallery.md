# Evidence Gallery

<div class="a4-meta-bar">
  <span><strong>Scope:</strong> verified captures only</span>
  <span><strong>Updated:</strong> 2026-12-31</span>
</div>

Every capture on this page comes from a real run saved in this repository. A4 graphical frames are captured from the genuine `-M iPhone-4` guest via QMP `pmemsave` of guest physical `0x4F700000` (640×960, `a8r8g8b8`, stride 2560) because the A4 QEMU build is headless (`--disable-sdl --disable-gtk --disable-vnc`). The generic ARM `virt` control VM screenshots are a separate baseline and are labeled as such.

## A4 Target (`-M iPhone-4`) — Interactive Desktop (M8/M9)

Boot 8 (`logs/a4-omarchy-graphical-8.log`, `logs/a4-omarchy-graphical-8-journal.txt`): `simpledrm` 640×960 fb0 at `0x4F700000`, greetd autologin, labwc + Quickshell, virtio keyboard/mouse input, clean `systemctl poweroff`.

<div class="a4-gallery">
  <figure class="a4-shot">
    <img src="../screenshots/a4-lock-screen.png" alt="A4 Quickshell lock screen on -M iPhone-4" />
    <figcaption class="a4-shot__cap">
      <strong>-M iPhone-4 · Quickshell lock screen</strong>
      640×960 portrait lock screen (clock, date, 6 PIN boxes, keypad) rendered on <code>simpledrmdrmfb</code>.
    </figcaption>
  </figure>

  <figure class="a4-shot">
    <img src="../screenshots/a4-lock-pin-filled.png" alt="A4 lock screen with PIN boxes filled" />
    <figcaption class="a4-shot__cap">
      <strong>-M iPhone-4 · PIN entered</strong>
      PIN <code>123456</code> delivered via QMP <code>input-send-event</code> to the virtio keyboard (<code>/dev/input/event0</code>).
    </figcaption>
  </figure>

  <figure class="a4-shot">
    <img src="../screenshots/a4-desktop.png" alt="A4 unlocked Omarchy desktop" />
    <figcaption class="a4-shot__cap">
      <strong>-M iPhone-4 · Unlocked desktop</strong>
      Omarchy A desktop after PAM unlock (top panel, desktop icons, dock) on genuine A4 emulation.
    </figcaption>
  </figure>

  <figure class="a4-shot">
    <img src="../screenshots/a4-terminal-uname.png" alt="A4 foot terminal showing uname -r" />
    <figcaption class="a4-shot__cap">
      <strong>-M iPhone-4 · foot terminal (<code>uname -r</code>)</strong>
      <code>Super+Return</code> opened foot; <code>uname -r</code> reports <code>6.17.0-rc1+</code>.
    </figcaption>
  </figure>

  <figure class="a4-shot">
    <img src="../screenshots/a4-terminal-proof.png" alt="A4 terminal showing on-disk proof file" />
    <figcaption class="a4-shot__cap">
      <strong>-M iPhone-4 · On-disk proof</strong>
      <code>touch a4-desktop-proof.txt</code> + <code>ls -l</code> in guest; file confirmed host-side via read-only <code>debugfs</code> after clean shutdown.
    </figcaption>
  </figure>

  <figure class="a4-shot">
    <img src="../screenshots/a4-shutdown-labwc-log.png" alt="A4 shutdown showing labwc log on VT1" />
    <figcaption class="a4-shot__cap">
      <strong>-M iPhone-4 · Clean shutdown</strong>
      After <code>systemctl poweroff</code>, labwc exits and its log is visible on VT1 before QEMU halt (<code>Power off not available: System halted instead</code>).
    </figcaption>
  </figure>
</div>

## A4 Target (`-M iPhone-4`) — Serial Captures

### First Linux shell (M7)

`scripts/run-a4.sh` booting `Linux 6.17.0-rc1+` with `kernel/dts/s5l8930-apple-n90.qemu-ios-min.dtb` and `kernel/initramfs-a4.cpio.gz` (634 KiB).

<div class="a4-tty">
  <div class="a4-tty__bar">
    <span>M7 VERIFIED · -M iPhone-4 · ttySAC0</span>
    <span class="a4-tty__src">logs/a4-serial-1.log</span>
  </div>
<pre><span class="t-dim">[    0.000000]</span> Linux version 6.17.0-rc1+ (clang version 23.1.4, LLD 23.1.7) #1 SMP PREEMPT
<span class="t-dim">[    0.000000]</span> CPU: ARMv7 Processor [410fc080] revision 0 (ARMv7), cr=10c5387d
<span class="t-dim">[    0.000000]</span> OF: fdt: Machine model: <span class="t-hi">Apple iPhone 4 (qemu-ios minimal)</span>
<span class="t-dim">[    0.000000]</span> earlycon: s5l0 at MMIO32 0x82500000 (options '')
<span class="t-dim">[    0.190000]</span> Memory: 388404K/524288K available (98304K cma-reserved, 0K highmem)
<span class="t-dim">[    0.760000]</span> clocksource: Switched to clocksource timer
<span class="t-dim">[    2.910000]</span> 82500000.serial: ttySAC0 at MMIO 0x82500000 (irq = 38, base_baud = 0) is a APPLE S5L
<span class="t-dim">[    2.920000]</span> printk: legacy console <span class="t-ok">[ttySAC0] enabled</span>
<span class="t-dim">[    5.420000]</span> Run /init as init process
<span class="t-ok">[a4-initramfs]</span> cmdline: earlycon=s5l,0x82500000 console=ttySAC0,115200 rdinit=/init panic=-1 loglevel=8 keep_bootcon
<span class="t-hi">~ #</span></pre>
</div>

### Omarchy A multi-user boot (M8)

`scripts/run-a4-rootfs.sh` mounting the 12.0 GiB ext4 image over transitional `virtio-mmio` (`/dev/vda`) and initializing `simpledrmdrmfb` at `0x4F700000`.

<div class="a4-tty">
  <div class="a4-tty__bar">
    <span>M8 VERIFIED · -M iPhone-4 · multi-user.target</span>
    <span class="a4-tty__src">logs/a4-omarchy-3.log</span>
  </div>
<pre><span class="t-dim">[    3.240000]</span> 82500000.serial: ttySAC0 at MMIO 0x82500000 (irq = 38, base_baud = 0) is a APPLE S5L
<span class="t-dim">[    3.370000]</span> [drm] Initialized simpledrm 1.0.0 for 4f700000.framebuffer on minor 0
<span class="t-dim">[    3.650000]</span> simple-framebuffer 4f700000.framebuffer: [drm] fb0: simpledrmdrmfb frame buffer device
<span class="t-dim">[    4.300000]</span> virtio_blk virtio0: [vda] 25165824 512-byte logical blocks (12.9 GB/12.0 GiB)
<span class="t-dim">[   26.610000]</span> systemd[1]: Queued start job for default target Multi-User System.
<span class="t-dim">...</span>
[<span class="t-ok">  OK  </span>] Started Serial Getty on ttySAC0.
[<span class="t-ok">  OK  </span>] Reached target Login Prompts.
[<span class="t-ok">  OK  </span>] Reached target Multi-User System.

Omarchy 6.17.0-rc1+ (ttySAC0)

<span class="t-hi">omarchy-a login:</span></pre>
</div>

### Graphical target (M8)

With blocking units masked on the kernel command line, systemd started `seatd`, `greetd`, and reached `graphical.target`. The visible desktop proof is in the M8/M9 section above.

<div class="a4-tty">
  <div class="a4-tty__bar">
    <span>M8 VERIFIED · -M iPhone-4 · graphical.target</span>
    <span class="a4-tty__src">logs/a4-omarchy-graphical-3.log</span>
  </div>
<pre>[<span class="t-ok">  OK  </span>] Started D-Bus System Message Bus.   <span class="t-dim">(after 1min 51s under TCG)</span>
[<span class="t-ok">  OK  </span>] Reached target Basic System.
[<span class="t-ok">  OK  </span>] Started Seat management daemon.
[<span class="t-ok">  OK  </span>] Started Omarchy A power profiles daemon.
[<span class="t-ok">  OK  </span>] Started Greeter daemon.
[<span class="t-ok">  OK  </span>] Started Serial Getty on ttySAC0.
[<span class="t-ok">  OK  </span>] Reached target Login Prompts.
[<span class="t-ok">  OK  </span>] Started User Login Management.
[<span class="t-ok">  OK  </span>] Reached target Multi-User System.
[<span class="t-ok">  OK  </span>] Reached target Graphical Interface.

Omarchy 6.17.0-rc1+ (ttySAC0)

<span class="t-hi">omarchy-a login:</span></pre>
</div>

---

## Control VM (`-M virt`) — Target UI Captures

These screenshots come from upstream QEMU 11.2.0 (`-M virt -cpu cortex-a7`, Alpine `linux-virt 7.3.11-0-virt`, `virtio-gpu-pci` + `pixman`). They establish what the unmodified Omarchy A userspace looks like at the iPhone 4's native 640×960 portrait geometry. Click any frame to enlarge.

<div class="a4-gallery">
  <figure class="a4-shot">
    <img src="../screenshots/task1-lock-cleanboot.png" alt="Clean boot lockscreen at 640x960 on generic virt VM" />
    <figcaption class="a4-shot__cap">
      <strong>-M virt · Clean-boot Lockscreen</strong>
      640×960 portrait frame rendered by Quickshell on Labwc before wallpaper decode completes.
    </figcaption>
  </figure>

  <figure class="a4-shot">
    <img src="../screenshots/perf1-desktop.png" alt="Lockscreen with wallpaper at 640x960 on generic virt VM" />
    <figcaption class="a4-shot__cap">
      <strong>-M virt · Wallpaper Loaded</strong>
      640×960 PIN prompt with full wallpaper under <code>QT_QUICK_BACKEND=software</code> + <code>WLR_RENDERER=pixman</code>.
    </figcaption>
  </figure>

  <figure class="a4-shot">
    <img src="../screenshots/task1-pin-after-123456.png" alt="All 6 PIN boxes filled on generic virt VM" />
    <figcaption class="a4-shot__cap">
      <strong>-M virt · PIN Input Proof</strong>
      Six digits entered after stopping <code>omarchy-powerd</code> to release <code>EVIOCGRAB</code> on input events.
    </figcaption>
  </figure>

  <figure class="a4-shot">
    <img src="../screenshots/perf1-unlocked.png" alt="Unlocked 640x960 desktop on generic virt VM" />
    <figcaption class="a4-shot__cap">
      <strong>-M virt · Unlocked 640×960 Desktop</strong>
      Target portrait layout (Camera, Firefox, Omacalc, Omactivity, Omaweb). Unlock time ~11 s under TCG.
    </figcaption>
  </figure>

  <figure class="a4-shot">
    <img src="../screenshots/desktop-01.png" alt="Earlier desktop capture at 944x995 on generic virt VM" />
    <figcaption class="a4-shot__cap">
      <strong>-M virt · Earlier 944×995 Capture</strong>
      Prior session before pinning <code>Virtual-1</code> to 640×960 via <code>wlr-randr</code>.
    </figcaption>
  </figure>
</div>
