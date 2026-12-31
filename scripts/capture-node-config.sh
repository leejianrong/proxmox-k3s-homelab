#!/usr/bin/env bash
# Copy each node's K3s config into config/k3s/nodes/. Asks for your sudo password.
# The config is filtered on the node, so the token never leaves it.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="$here/../config/k3s/nodes"
read -r -a nodes <<<"${NODES:-k3s-server-01 k3s-worker-01 k3s-worker-02}"
filter="$(base64 -w0 "$here/redact-k3s-config.awk")"
mkdir -p "$out"

for node in "${nodes[@]}"; do
  echo "== $node"
  tmp="$(ssh "$node" mktemp)"
  # -t lets sudo ask for the password.
  # shellcheck disable=SC2029
  ssh -t "$node" "sudo awk \"\$(echo $filter | base64 -d)\" /etc/rancher/k3s/config.yaml > $tmp"
  # shellcheck disable=SC2029
  ssh "$node" "cat $tmp; rm -f $tmp" >"$out/$node.yaml"
  cat "$out/$node.yaml"
done
echo "Saved to config/k3s/nodes/. Read the files before you commit them."
