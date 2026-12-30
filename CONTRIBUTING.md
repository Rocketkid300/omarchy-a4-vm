# Contributing & Workflow

## Branching
- `main` tracks stable, verified milestones.
- Do risky QEMU, kernel, or documentation changes on short-lived branches (`exp/*`, `feat/*`, `fix/*`, `docs/*`).
- Push the branch, wait for GitHub Actions `CI` to pass, and fast-forward or merge via PR into `main`.

## Local branch guard (GitHub Free compensating control)
Server-side branch protection/rulesets return HTTP 403 on GitHub Free private repositories.
Enable the versioned `pre-push` hook on each clone:

```bash
./scripts/install-git-hooks.sh
```

It blocks deleting `refs/heads/main` and non-fast-forward (force) pushes to `refs/heads/main`, while keeping normal fast-forward pushes and feature branches unlocked. See `docs/development/GIT_WORKFLOW.md`.

## Before pushing
```bash
bash -n scripts/*.sh scripts/hooks/pre-push
python3 -m py_compile scripts/vmctl.py scripts/blocks-to-raw.py
dtc -I dts -O dtb -o /tmp/a4.dtb kernel/dts/s5l8930-apple-n90.qemu-ios-min.dts
git status --short
```

If `.venv/bin/mkdocs` is installed:
```bash
.venv/bin/mkdocs build --strict
```

## Safety rules
- Never modify `disks/omarchy-a4-root.raw` or backups under `disks/backups/`.
- Never commit disk images, build trees, source checkouts, secrets, or private keys.
- Never add `git push --force` / `git push -f` to any script (enforced in CI).
- Never rewrite history without explicit approval.
