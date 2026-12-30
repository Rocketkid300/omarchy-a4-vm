## Summary

## Target & milestone
- **Machine:** `-M iPhone-4` (A4/S5L8930) / `-M virt` (control VM) / docs / build
- **Milestone:** M6 / M7 / M8 / M9 / M10 / M11 / docs / CI
- **Revisions:** QEMU commit, kernel commit, patch state

## Reproduction
- Commands run:
- Serial log / evidence path:
- Source references (file:line):

## Evidence / testing
- [ ] `mkdocs build --strict` passes
- [ ] `python3 scripts/artifact-manifest.py` + tests pass
- [ ] No disk images / `.venv/` / `site/` / local build trees added
- [ ] No secrets / keys / credentials / private paths added

## Safety
- [ ] No disk images/backups modified or committed
- [ ] No force-push/history rewrite
- [ ] `-M virt` results labelled separately from `-M iPhone-4`

## Docs
- [ ] README / PROGRESS / docs updated if claims changed
