# Test plan (once qemu-system-arm is rebuilt with virt-allow-cortex-a8.patch)

Binary under test:
  LD_LIBRARY_PATH=~/Projects/omarchy-a4-vm/vm/root/usr/lib \
  QEMU_DATADIR=~/Projects/omarchy-a4-vm/vm/root/usr/share/qemu \
  <rebuilt-qemu-system-arm>

1) Allowlist sanity (should accept cortex-a8 on virt now):
   qemu-system-arm -M virt -cpu cortex-a8 -S -nographic -monitor none
   Expect: no "Invalid CPU model" error (may complain about missing kernel).

2) User-requested config (EL3/secure, no virt, GICv2 implied, 1 CPU):
   qemu-system-arm -M virt,secure=on,virtualization=off,highmem=off \
     -cpu cortex-a8 -smp 1 -m 512M -nographic \
     -kernel <armv7-zImage> -initrd <initramfs.cpio.gz> \
     -append "console=ttyAMA0 earlycon loglevel=8 keep_bootcon"
   Watch for: PSCI method in DT (smc expected), timer bringup, earlycon output.
   Known likely failure: hang/no timer IRQ because cortex-a8 has no ARM generic timer but virt DT advertises arm,armv7-timer.

3) Control: same with cortex-a15 (should boot further on same kernel):
   qemu-system-arm -M virt,secure=on,virtualization=off,highmem=off \
     -cpu cortex-a15 -smp 1 -m 512M -nographic \
     -kernel <armv7-zImage> -initrd <initramfs.cpio.gz> \
     -append "console=ttyAMA0 earlycon"

4) Conduit/EL3 probe (monitor): inspect psci-conduit, EL, dtb timer node.
   Add -machine dumpdtb=/tmp/virt-a8.dtb then: dtc -I dtb -O dts /tmp/virt-a8.dtb | grep -B2 -A15 'psci\|timer'

5) realview-pb-a8 baseline (exact A8 CPU, no patch needed):
   qemu-system-arm -M realview-pb-a8 -cpu cortex-a8 -m 512M -nographic \
     -kernel <armv7-zImage> -initrd <initramfs.cpio.gz> \
     -append "console=ttyAMA0 earlycon"
   Note: needs a kernel built with CONFIG_ARCH_REALVIEW (Alpine linux-virt armv7 lacks it).

6) Negative check (unpatched binary): confirm original reject message remains reproducible.
