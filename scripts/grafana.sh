#!/usr/bin/env bash
# Open Grafana through a tunnel, or show the admin password.
#   scripts/grafana.sh open|password
set -euo pipefail
export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}"
CONTEXT=k3s-homelab
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

case "${1:-}" in
  password)
    value="$(kubectl --context "$CONTEXT" -n monitoring get secret grafana-admin \
      -o jsonpath='{.data.admin-password}' | base64 -d)"
    if [[ -n "${WAYLAND_DISPLAY:-}" ]] && command -v wl-copy >/dev/null; then
      printf '%s' "$value" | wl-copy
      echo "Password for 'admin' copied to the clipboard."
    else
      printf '%s\n' "$value"
    fi
    ;;
  open)
    port="$(python3 -I "$here/free-port.py" 3000)"
    echo "Grafana: http://localhost:$port  (user 'admin', Ctrl+C to close)"
    trap 'exit 0' INT TERM
    kubectl --context "$CONTEXT" -n monitoring port-forward service/monitoring-grafana "$port:80" >/dev/null
    ;;
  *) echo "usage: $0 open|password" >&2; exit 2 ;;
esac
