# Troubleshooting

## `flex` wrapper launches GUI / hangs build
Use real flex:
```bash
PATH=/usr/bin:/bin LEX=/usr/bin/flex make ...
```

## QEMU boots but no Linux output
- Ensure DTB has correct UART node and bootargs include `earlycon=s5l,0x82500000 console=ttySAC0,115200`.
- Ensure loader passed DTB (our patched `-M iPhone-4` path does).

## Rootfs boot stalls on start jobs
- Check serial log for `A start job is running for ...`.
- Mask non-essential services for bring-up (see `scripts/run-a4-rootfs.sh`).

## Patch does not apply
- Confirm qemu-ios is on pinned commit from `dependencies.lock`.
- Run `git apply --check patches/qemu/ipad1-linux-loader.patch`.
