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

echo "== no plain Secret manifests"
# The repo is public. Commit a SealedSecret instead. A Secret with no data or
# stringData holds no value (a token request, for example) and is allowed.
plain="$(git ls-files -z '*.yaml' '*.yml' '*.json' | xargs -0 -r awk '
  function done_doc() { if (secret && values) print file; secret = values = 0 }
  FNR == 1 { done_doc() }
  /^---/ { done_doc(); next }
  { file = FILENAME }
  /^[[:space:]-]*"?kind"?:[[:space:]]*"?Secret"?,?[[:space:]]*$/ { secret = 1 }
  /^[[:space:]]*"?(data|stringData)"?:/ { values = 1 }
  END { done_doc() }')"
if [[ -n "$plain" ]]; then
  echo "FAIL: plain Secret with values in:" >&2
  echo "$plain" >&2
  exit 1
fi

echo "== gitleaks (all commits)"
gitleaks git --no-banner --redact .
