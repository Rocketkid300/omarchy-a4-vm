# Security / Privacy

## Do not commit
- VM disk images / backups (`disks/`, `*.raw`, `*.img`, `*.qcow2`)
- SSH private keys, API tokens, passwords, cookies
- `.env` files or host-specific secrets

## Reporting
This is a private repo. If a credential is exposed, rotate/revoke it immediately and remove it from tracked files. Do not rewrite history without an approved backup/plan.

## Automated checks
- Dependabot monitors GitHub Actions updates.
- CI validates shell syntax, Python syntax, DTS compile, patch presence.
