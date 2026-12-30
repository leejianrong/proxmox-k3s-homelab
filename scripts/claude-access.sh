#!/usr/bin/env bash
# Give the Claude Code agent limited access to the K3s nodes, or take it away.
# Run this yourself on the workstation: it uses your own SSH aliases and sudo.
#
#   scripts/claude-access.sh setup
#   scripts/claude-access.sh remove
# Some ssh commands expand local values on purpose.
# shellcheck disable=SC2029
set -euo pipefail

NODES=(k3s-server-01 k3s-worker-01 k3s-worker-02)
SERVER=k3s-server-01
SERVER_IP=192.168.8.20
KEY="$HOME/.ssh/id_ed25519_claude"
SSH_SNIPPET="$HOME/.ssh/config.d/claude-homelab"
KUBECONFIG_OUT="$HOME/.kube/claude-homelab"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

node_address() { ssh -G "$1" | awk '$1 == "hostname" { print $2 }'; }

setup() {
  # The address the nodes see us come from. The key only works from there.
  local source_ip
  source_ip="${SOURCE_IP:-$(ip -4 route get "$SERVER_IP" | sed -n 's/.* src \([0-9.]*\).*/\1/p')}"
  [[ -n "$source_ip" ]] || { echo "Cannot find this workstation's address. Set SOURCE_IP." >&2; exit 1; }

  [[ -f "$KEY" ]] || ssh-keygen -q -t ed25519 -N '' -C claude-agent -f "$KEY"
  local pubkey
  pubkey="$(cat "$KEY.pub")"

  for node in "${NODES[@]}"; do
    echo "== $node"
    ssh "$node" "sudo bash -s -- '$source_ip' '$pubkey'" <<'REMOTE'
set -euo pipefail
id claude >/dev/null 2>&1 || useradd --create-home --shell /bin/bash claude
usermod --groups systemd-journal claude   # replaces all extra groups, so no sudo
install -d -o root -g root -m 755 /home/claude/.ssh
# Owned by root, so the account cannot loosen its own restrictions.
printf 'from="%s",restrict %s\n' "$1" "$2" > /home/claude/.ssh/authorized_keys
chmod 644 /home/claude/.ssh/authorized_keys
REMOTE
  done

  echo "== SSH aliases"
  install -d -m 700 "$HOME/.ssh/config.d"
  : > "$SSH_SNIPPET"
  for node in "${NODES[@]}"; do
    printf 'Host claude-%s\n  HostName %s\n  HostKeyAlias %s\n  User claude\n  IdentityFile %s\n  IdentitiesOnly yes\n  IdentityAgent none\n\n' \
      "$node" "$(node_address "$node")" "$(node_address "$node")" "$KEY" >> "$SSH_SNIPPET"
  done
  if ! grep -qxF 'Include config.d/claude-homelab' "$HOME/.ssh/config"; then
    cp "$HOME/.ssh/config" "$HOME/.ssh/config.bak"
    { printf 'Include config.d/claude-homelab\n\n'; cat "$HOME/.ssh/config.bak"; } > "$HOME/.ssh/config"
  fi

  echo "== read-only kubectl login"
  ssh "$SERVER" 'sudo k3s kubectl apply -f -' < "$HERE/claude-view-rbac.yaml"
  local get='sudo k3s kubectl -n claude-access get secret claude-view-token -o jsonpath'
  local ca="" token=""
  for _ in 1 2 3 4 5; do
    token="$(ssh "$SERVER" "$get='{.data.token}'" | base64 -d)"
    [[ -n "$token" ]] && break
    sleep 2
  done
  ca="$(ssh "$SERVER" "$get='{.data.ca\.crt}'")"
  [[ -n "$token" && -n "$ca" ]] || { echo "The token was not created." >&2; exit 1; }
  install -d -m 700 "$HOME/.kube"
  ( umask 077; cat > "$KUBECONFIG_OUT" <<CONFIG
apiVersion: v1
kind: Config
clusters:
  - name: k3s-homelab
    cluster:
      server: https://$SERVER_IP:6443
      certificate-authority-data: $ca
users:
  - name: claude-view
    user:
      token: $token
contexts:
  - name: k3s-homelab-view
    context: {cluster: k3s-homelab, user: claude-view}
current-context: k3s-homelab-view
CONFIG
  )
  chmod 600 "$KUBECONFIG_OUT"
  echo "Done."
}

remove() {
  # Cluster first, so a half-finished removal never leaves the token valid.
  ssh "$SERVER" 'sudo k3s kubectl delete --ignore-not-found -f -' < "$HERE/claude-view-rbac.yaml"
  for node in "${NODES[@]}"; do
    echo "== $node"
    ssh "$node" 'if id claude >/dev/null 2>&1; then sudo pkill -u claude || true; sudo userdel --remove claude; fi'
  done
  rm -f "$KEY" "$KEY.pub" "$SSH_SNIPPET" "$KUBECONFIG_OUT"
  echo "Removed. The Include line in ~/.ssh/config is now harmless."
}

case "${1:-}" in
  setup) setup ;;
  remove) remove ;;
  *) echo "usage: $0 setup|remove" >&2; exit 2 ;;
esac
