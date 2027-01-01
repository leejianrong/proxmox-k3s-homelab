#!/usr/bin/env bash
# Harden one node at a time. Asks for your sudo password on the node.
#   scripts/harden-node.sh ssh NODE     SSH settings, undone unless a new login works
#   scripts/harden-node.sh audit NODE   Kubernetes audit log (server node, restarts K3s)
set -euo pipefail
# The single-quoted blocks below are meant to expand on the node, not here.
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
files="$here/../config/node"
usage() { echo "usage: $0 ssh|audit NODE" >&2; exit 2; }
[[ $# -eq 2 ]] || usage
node="$2"

# Run a script on the node as root, with the named files beside it.
remote() {
  local script="$1" dir
  shift
  dir="$(ssh "$node" mktemp -d)"
  scp -q "$@" "$node:$dir/"
  # shellcheck disable=SC2029
  printf '%s\n' "set -eu" "cd $dir" "$script" | ssh "$node" "cat > $dir/run.sh"
  # -t lets sudo ask for the password.
  # shellcheck disable=SC2029
  ssh -t "$node" "sudo sh $dir/run.sh; code=\$?; rm -rf $dir; exit \$code"
}

# The quoted blocks expand on the node, not here.
# shellcheck disable=SC2016
case "$1" in
  ssh)
    remote '
target=/etc/ssh/sshd_config.d/00-hardening.conf
install -m 0644 sshd-hardening.conf $target
sshd -t || { rm -f $target; echo "sshd rejected the file, nothing changed" >&2; exit 1; }
# Undo by itself in three minutes, unless the login test cancels it.
systemd-run --quiet --collect --unit=harden-undo --on-active=180 \
  /bin/sh -c "rm -f $target; systemctl reload ssh"
systemctl reload ssh' "$files/sshd-hardening.conf"

    echo "Testing a new login to $node..."
    if ssh -o ControlMaster=no -o ControlPath=none -o ConnectTimeout=10 "$node" true; then
      echo "Login works. Keeping the change (sudo may ask again)."
      ssh -t "$node" sudo systemctl stop harden-undo.timer
      echo "ok: $node"
    else
      echo "FAIL: could not log in. The node undoes the change within 3 minutes." >&2
      exit 1
    fi
    ;;
  audit)
    remote '
k3s=/var/lib/rancher/k3s/server
dropin=/etc/rancher/k3s/config.yaml.d/10-audit.yaml
[ -d $k3s ] || { echo "not a K3s server node" >&2; exit 1; }
install -d -m 0700 $k3s/logs /etc/rancher/k3s/config.yaml.d
install -m 0600 audit-policy.yaml $k3s/audit-policy.yaml
install -m 0600 audit.yaml $dropin
echo "Restarting K3s. Apps keep running, the API is away for about a minute."
if systemctl restart k3s && sleep 30 && systemctl is-active --quiet k3s && [ -s $k3s/logs/audit.log ]; then
  echo "ok: audit log is being written to $k3s/logs/audit.log"
else
  rm -f $dropin
  systemctl restart k3s
  echo "FAIL: removed the setting and restarted K3s" >&2
  exit 1
fi' "$files/audit-policy.yaml" "$files/audit.yaml"
    ;;
  *) usage ;;
esac
