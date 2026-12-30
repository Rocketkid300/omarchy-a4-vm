# virt + cortex-a8 (A4-class) feasibility (QEMU v11.2.0 source)

## (1) Exact blockers in virt for cortex-a8
- **Allowlist (hard blocker, trivial):** `hw/arm/virt.c` `virt_get_valid_cpu_types()` (v11.2.0 ~L4135) allows TCG only `cortex-a7,cortex-a15,max-v8` (+ aarch64-only models/max/host). `virt_get_default_cpu_type()` returns `cortex-a15` (TCG). Evidence: running built 11.2.0 binary gives `-M virt -cpu cortex-a8` => `Invalid CPU model: cortex-a8 / The valid models are: cortex-a7, cortex-a15, max-v8, max`.
- **Not blocked by 32-bit-specific virt code:** `machvirt_init()` has no explicit 32-bit reject; it computes `aarch64` from CPU prop and only gates highmem_ecam/ACPI/MTE. `secure` is allowed under TCG (`machvirt_init`: error only if `secure && !tcg_enabled() && !qtest_enabled()`). GICv2 default is fine; GICv5 rejects secure/virt.
- **Real blocker beyond allowlist = timer/CPU-feature mismatch:** `fdt_add_timer_nodes()` (~L487) always emits `arm,armv7-timer` (PPI set incl. SEC/NS PHYS/VIRT/HYP timers). cortex-a8 model (`target/arm/tcg/cpu32.c` `cortex_a8_initfn`, MIDR 0x410fc080) sets V7/NEON/THUMB2EE/DUMMY_C15_REGS/**EL3**/PMU/VFPv3+NEON but **NO `ARM_FEATURE_GENERIC_TIMER`**, **NO EL2/V7VE/V7MP**. So virt DT promises arch timer the A8 CPU cannot provide => Linux timer bringup likely hangs/no interrupts. (This is a fundamental virt-vs-A8 mismatch, not an allowlist issue.)
- **PSCI conduit selection mismatch:** `machvirt_init()` (~L2968): `secure&&firmware_loaded => DISABLED; else if (virt) => SMC; else => HVC`. For requested `secure=on,virtualization=off` this picks **HVC**. But A8 has no EL2; HVC is architecturally UNDEF without EL2 (PSCI TCG handler `target/arm/tcg/psci.c:arm_is_psci_call` matches EXCP_HVC/EXCP_SMC by conduit, but HVC must trap as HVC first). SMC->EL3 is the right conduit for A8+secure (A8 has EL3).

## (2) PSCI/EL3 analysis for 32-bit TCG with security extensions
- cortex-a8 advertises EL3 (`set_feature ARM_FEATURE_EL3`) and ID_PFR1=0x11 (security ext). `machvirt_init` leaves `has_el3` true when `secure=on` (it only clears it when `!secure`), and clears `has_el2` when `!virt` if property exists (A8 has no EL2 prop => no-op).
- `hw/arm/boot.c` `arm_load_kernel()` (~L1240): boot_el = 3 if EL3 else 2 if EL2 else 1; for Linux+`!secure_boot` it forces EL2 if present else **EL1**. It disables PSCI when `(HVC && boot_el>=2) || (SMC && boot_el==3)`. For A8/Linux/secure=off boot (boot_el becomes 1) **SMC is NOT disabled** and is viable (trap to EL3). HVC is also "not disabled" by this logic but is bad on no-EL2 CPU.
- `do_cpu_reset()` (boot.c) for 32-bit Linux enters NS/EL1 path when not secure_boot; secondary CPUs held via `start-powered-off` + PSCI conduit. QEMU TCG PSCI (`psci.c`) implements CPU_ON/OFF/SUSPEND for both conduits.
- Verdict on EL3: **QEMU A8 model has EL3; TCG PSCI SMC path is plausible** (secure=on, no firmware => SMC conduit after patch). But you must also handle missing arch timer (see #1). `secure_boot` is not set by virt, so kernel enters at NS EL1 (normal).

## (3) Verdict: virt+cortex-a8 feasible?
- **Feasible only as a small-source patch for "boots far enough to test CPU" NOT for real Linux-on-virt boot.** 1-line allowlist change is necessary but **not sufficient**.
- Minimum patch: (a) add `cortex-a8` in `virt_get_valid_cpu_types` TCG list; (b) select SMC conduit when `secure && !virt && !firmware_loaded` (patch saved: `virt-allow-cortex-a8.patch`, generated against v11.2.0). 
- Still broken for Linux: missing `ARM_FEATURE_GENERIC_TIMER` means virt's DT timer is unusable on A8; no EL2; no V7VE. Making it boot Linux-on-virt would require either faking generic timer on A8 (hurts A4 fidelity) or adding a non-arch-timer DT path — both larger/invasive and diverge from "virt" contract.
- Confidence: **high** on blockers/paths (read from v11.2.0 source); **medium** on "SMC PSCI will fully work on A8 TCG" (not runtime-tested with a patched build).

## (4) realview-pb-a8 as exact-CPU fallback
- `hw/arm/realview.c` `realview_pb_a8_init` / `BOARD_PB_A8`: default CPU `cortex-a8`, no CPU allowlist (qemu accepts any -cpu). Board **disables EL3** (`if (has_el3) set has_el3 false`), is_pb=1, non-mpcore. Memory: RAM alias 0 + high at 0x70000000 (loader_start 0x70000000, board_id 0x769). GIC `TYPE_REALVIEW_GIC` at 0x1e000000. Devices: SP804 timers @0x10011000/0x10012000 irq4/5; PL011 x4 @0x10009000.. irq12-15; PL050 kbd/mouse; PL061 GPIOs; **PL111 CLCD** @0x10020000 irq23 (framebuffer-memory=sysmem); **PL181 MMCI** @0x10005000 irq17/18 (card detect wired to sysctl/gpio); **smc91c111** @0x4e000000 irq28; PL041 AACI; versatile PCI. `arm_load_kernel` used (DTB supported if passed).
- **Kernel support: poor for modern Alpine.** Alpine aports armv7 `config-lts.armv7` and community `config-virt.armv7` contain no `CONFIG_ARCH_REALVIEW/REALVIEW` (verified via curl grep). Mainline realview support is legacy (mach-realview DT); modern `linux-virt`/multi_v7 Alpine configs are unlikely to include it. So realview-pb-a8 gives exact A8 CPU but likely **cannot boot modern Alpine linux-virt 7.3** without a custom kernel enabling ARCH_REALVIEW + realview DT + PL111/PL181/smc91c111.
- Graphics/storage practicalities: PL111 is simple framebuffer (good for "graphics"), PL181 gives SD; but needs kernel drivers + DT/board support. SMP limited (A8 UP in this board config).

## (5) vexpress-a9 CPU constraints
- `hw/arm/vexpress.c` `vexpress_a9_class_init` sets `valid_cpu_types = {"cortex-a9"}` only (vexpress-a15 allows only cortex-a15). Binary confirms: `-M vexpress-a9 -cpu cortex-a8` => `The only valid type is: cortex-a9`. Board wires A9MPCore private peripherals (`hw/cpu/a9mpcore.h`, a9_daughterboard, cortex-a9-gic compat). **Cannot take cortex-a8** without non-trivial board+periph changes (not a drop-in).

## Files produced
- Patch: `/tmp/opencode/research/virt-a8/virt-allow-cortex-a8.patch`
- Sources consulted (downloaded): `virt.c`, `vexpress.c`, `boot.c`, `cpu.c`, `target/arm/tcg/cpu32.c`, `psci.c`, `realview.c` (QEMU tag v11.2.0).
