#!/usr/bin/env bash
# Scan our manifests and rendered charts for risky settings. Accepted findings
# are listed with their reasons in .trivyignore.yaml.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
for tool in helm trivy; do
  command -v "$tool" >/dev/null || { echo "Install $tool first." >&2; exit 1; }
done
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
uv run --frozen python scripts/render-manifests.py "$out"
trivy config --quiet --severity HIGH,CRITICAL --exit-code 1 \
  --ignorefile .trivyignore.yaml "$out"
