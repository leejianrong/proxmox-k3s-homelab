#!/usr/bin/env bash
# Write the two platform files that register an app. Review them, then open a
# pull request.
#   scripts/new-app.sh NAME https://github.com/OWNER/REPO
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
name="${1:-}"
repo="${2:-}"
[[ "$name" =~ ^[a-z][a-z0-9-]*$ && "$repo" =~ ^https://github\.com/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] ||
  { echo "usage: $0 NAME https://github.com/OWNER/REPO" >&2; exit 2; }
for target in "cluster/apps/$name.yaml" "cluster/security/$name.yaml"; do
  [[ ! -e "$target" ]] || { echo "$target already exists." >&2; exit 1; }
done
sed -e "s/myapp/$name/g" -e "s|REPO_URL|$repo|g" templates/app/platform/app.yaml >"cluster/apps/$name.yaml"
sed "s/myapp/$name/g" templates/app/platform/namespace.yaml >"cluster/security/$name.yaml"
echo "Wrote cluster/apps/$name.yaml and cluster/security/$name.yaml."
