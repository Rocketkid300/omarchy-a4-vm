# Contributing (internal workflow)

## Branching
- `main` = stable/pushed milestones.
- Use short-lived branches for risky experiments (e.g. `exp/a4-greetd-simplefb`).

## Commits
- Small, meaningful commits.
- Include evidence paths in commit messages/body when claiming a milestone.
- Do not commit disks, build trees, source checkouts, secrets, or private keys.

## Before pushing
```bash
bash -n scripts/*.sh
python3 -m py_compile scripts/vmctl.py scripts/blocks-to-raw.py
dtc -I dts -O dtb -o /tmp/a4.dtb kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts
git status --short
```

## Safety rules
- Never modify `disks/omarchy-a4-root.raw` or backup under `disks/backups/`.
- Never use destructive `pkill -f` patterns that can match own shell.
- Never force-push/rewrite history without explicit approval.
