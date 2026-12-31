#!/usr/bin/env bash
# Open Headlamp through a tunnel, or make a login token for it.
#   scripts/headlamp.sh open
#   scripts/headlamp.sh token [duration]   (default 8h)
set -euo pipefail
export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}"
CONTEXT=k3s-homelab
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Put the token on the clipboard so it does not stay on screen.
token() {
  local value
  value="$(kubectl --context "$CONTEXT" -n headlamp create token headlamp-viewer --duration="$1")"
  if [[ -n "${WAYLAND_DISPLAY:-}" ]] && command -v wl-copy >/dev/null; then
    printf '%s' "$value" | wl-copy
  elif [[ -n "${DISPLAY:-}" ]] && command -v xclip >/dev/null; then
    printf '%s' "$value" | xclip -selection clipboard
  else
    printf '%s\n' "$value"
    return
  fi
  echo "Token copied to the clipboard. It lasts $1."
}

case "${1:-}" in
  token) token "${2:-8h}" ;;
  open)
    port="$(python3 -I "$here/free-port.py" 4466)"
    echo "Headlamp: http://localhost:$port  (Ctrl+C to close)"
    echo "Token: run 'make headlamp-token' in another terminal."
    trap 'exit 0' INT TERM
    kubectl --context "$CONTEXT" -n headlamp port-forward service/headlamp "$port:80" >/dev/null
    ;;
  *) echo "usage: $0 open|token [duration]" >&2; exit 2 ;;
esac
