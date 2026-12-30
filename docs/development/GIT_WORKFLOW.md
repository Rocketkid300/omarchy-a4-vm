# Git Workflow & Branch Protection

<div class="a4-meta-bar">
  <span><strong>Repository:</strong> <code>Rocketkid300/omarchy-a4-vm</code> (private)</span>
  <span><strong>Plan:</strong> GitHub Free (<code>plan: null</code>)</span>
  <span><strong>Protection:</strong> <span class="a4-st a4-st--warn">Client-side guard active</span></span>
</div>

## Server-side branch protection limitation (verified 2026-12-30)

We queried all three GitHub protection APIs for `Rocketkid300/omarchy-a4-vm` (`private: true`, `visibility: private`, owner type `User`):

| Endpoint | HTTP status | Response |
|---|---:|---|
| `GET/POST /repos/Rocketkid300/omarchy-a4-vm/rulesets` | **403** | `"Upgrade to GitHub Pro or make this repository public to enable this feature."` |
| `GET /repos/Rocketkid300/omarchy-a4-vm/branches/main/protection` | **403** | `"Upgrade to GitHub Pro or make this repository public to enable this feature."` |
| `GET /repos/Rocketkid300/omarchy-a4-vm/rules/branches/main` | **403** | `"Upgrade to GitHub Pro or make this repository public to enable this feature."` |

Per project policy, we **did not** make the repository public and **did not** purchase GitHub Pro. `branches/main` therefore remains `protected: false` server-side on GitHub.

## Active compensating controls

1. **Versioned `pre-push` hook (`scripts/hooks/pre-push`):** enabled locally via `./scripts/install-git-hooks.sh` (`core.hooksPath = scripts/hooks`).
   - **Blocks** deleting `refs/heads/main`.
   - **Blocks** non-fast-forward (force) pushes to `refs/heads/main`.
   - **Allows** normal fast-forward pushes to `main` and all feature-branch pushes (owner is never locked out).
2. **CI script guard (`.github/workflows/ci.yml`):** fails any push or PR if a script under `scripts/` contains `git push --force`, `git push -f`, or branch deletion of `main`.
3. **Feature-branch workflow:** do risky QEMU, kernel, or documentation changes on short-lived branches (`exp/*`, `feat/*`, `docs/*`, `fix/*`), push the branch, confirm GitHub Actions `CI` passes, then merge fast-forward (or via PR) into `main`.

## Enable the guard on a fresh clone

```bash
./scripts/install-git-hooks.sh
```

Dry-test results recorded 2026-12-30:

- Deleting `refs/heads/main` → **BLOCKED (exit 1)**
- Non-fast-forward push to `refs/heads/main` → **BLOCKED (exit 1)**
- Fast-forward push to `refs/heads/main` → **ALLOWED (exit 0)**
- New feature branch push → **ALLOWED (exit 0)**

## When GitHub Pro becomes available

If the account is later upgraded, create an active branch ruleset on `main` blocking deletions and non-fast-forward updates while keeping direct owner pushes unlocked until PR review is needed. Do not enable required status checks until every CI job is green and stable.
