#!/usr/bin/env bash
# Enable versioned git hooks from scripts/hooks for this local checkout.
# Compensates for GitHub Free not enforcing branch protection on private repos.
set -euo pipefail
PROJ="$(cd "$(dirname "$0")/.." && pwd)"
chmod +x "$PROJ/scripts/hooks/pre-push"
git -C "$PROJ" config core.hooksPath scripts/hooks
echo "Configured local git core.hooksPath -> scripts/hooks"
echo "Active protection on refs/heads/main: blocks deletion and non-fast-forward pushes."
