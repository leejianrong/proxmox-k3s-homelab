#!/usr/bin/env bash
# Checks for shell scripts and secrets. The pre-push hook and CI both run this.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if command -v shellcheck >/dev/null; then
  shellcheck=(shellcheck)
elif command -v uvx >/dev/null; then
  shellcheck=(uvx --from shellcheck-py==0.12.0.* shellcheck)
else
  echo "Install shellcheck or uv first." >&2
  exit 1
fi
command -v gitleaks >/dev/null || { echo "Install gitleaks first." >&2; exit 1; }

echo "== shellcheck"
git ls-files -z '*.sh' .githooks | xargs -0 "${shellcheck[@]}"

echo "== gitleaks (all commits)"
gitleaks git --no-banner --redact .
