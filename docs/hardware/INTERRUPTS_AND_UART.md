# Interrupts (PL192 VIC) & UART0

<div class="a4-meta-bar">
  <span><strong>Interrupt controller:</strong> 4× ARM PL192 VIC</span>
  <span><strong>Console:</strong> UART0 @ <code>0x82500000</code> → <code>ttySAC0</code></span>
</div>

## VIC daisy-chain

S5L8930 routes 128 interrupt lines across four daisy-chained ARM PL192 controllers (`VIC3 → VIC2 → VIC1 → VIC0 → CPU`). In `ipad1.c:1590–1602`, only `VIC0` connects directly to `ARM_CPU_IRQ` and `ARM_CPU_FIQ`; each higher VIC sets `PL192(s->vic[i])->daisy = PL192(s->vic[i - 1])`.

The helper `ipad1_irq(s, irq)` (`ipad1.c:454`) converts a flat global IRQ number `n` into `vic[n / 32]`, input pin `n % 32`. That explains why the same interrupt looks like two different numbers between QEMU C code and the Linux device tree:

- **UART0:** QEMU `S5L8930_IRQ_UART(0) = 0x16` → `VIC0` line `0x16` (22) → Linux virtual IRQ **`38`** in `dmesg`.
- **Timer0:** QEMU `S5L8930_IRQ_TIMER0 = 0x06` → `VIC0` line `0x06`.
- **`virtio-mmio`:** QEMU `0x30` (`48`) → `VIC1` (`48 / 32 = 1`) line `0x10` (`48 % 32 = 16`).

<div class="a4-diagram-plate">
  <img src="../../assets/diagrams/interrupt-routing.svg" alt="4x ARM PL192 VIC daisy-chain diagram showing wired S5L8930 interrupts and the shared IRQ 0x30 line between VXD and virtio-mmio" />
</div>

### The IRQ `0x30` collision

Our patch comment at `ipad1.c:2111` claims `0x30` is unused by the S5L8930 model. Reading line `1827` and line `1987` of the same file proves otherwise:

```c
/* ipad1.c:1986–1987 */
/* VXD, the H.264 decoder (DT vxd: reg 0x85000000, interrupt 0x30). */
sysbus_create_simple("s5l8920.vxd", 0x85000000, ipad1_irq(s, 0x30));
```

Linux doesn't bind `s5l8920.vxd` yet, so `virtio_blk` sees no spurious interrupts today. Once we harden M6 (or add multimedia nodes), `virtio-mmio` must move to a free IRQ line.

---

## UART0 console path

<div class="a4-diagram-plate">
  <img src="../../assets/diagrams/uart-and-userspace.svg" alt="UART0 serial console data flow and Omarchy userspace boot pipeline showing where M8 stops today" />
</div>

One subtle quirk worth remembering if serial RX/TX ever acts strangely: `qemu-ios` instantiates UART0 using **`exynos4210_uart_create(...)`** (`ipad1.c:2079`), while our Linux DTS binds **`apple,s5l-uart`** via `drivers/tty/serial/samsung_tty.c`. Both belong to the Samsung UART register family, so `earlycon=s5l,0x82500000` and `console=ttySAC0,115200` work cleanly in practice — even though `dmesg` emits the harmless `uart: failed to enable baudclk` line because our minimal DTS supplies only fixed `osc24M` without a PMGR clock driver.

### One systemd quirk on `ttySAC0`

Look at `logs/a4-omarchy-3.log` and `logs/a4-omarchy-graphical-3.log`:

```text
Expecting device /dev/ttySAC0...
[***   ] (5 of 5) A start job is running for /dev/ttySAC0 (28s / 3min)
```

Because `ttySAC0` is enabled very early and udev coldplug stalls/lags under TCG, systemd waits on `dev-ttySAC0.device` until it times out or resolves. That is tracked in [Issue #5](https://github.com/Rocketkid300/omarchy-a4-vm/issues/5).
