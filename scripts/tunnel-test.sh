#!/usr/bin/env bash
# Publish a throwaway page through a Cloudflare quick tunnel. No account needed.
# Anyone with the address can open it. The pod stops by itself after two hours.
#   scripts/tunnel-test.sh up|down
set -euo pipefail
export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}"
CONTEXT="${CONTEXT:-k3s-homelab}"
NS=tunnel-test
k() { kubectl --context "$CONTEXT" "$@"; }

case "${1:-}" in
  up)
    k create namespace "$NS" >/dev/null
    k -n "$NS" apply -f - >/dev/null <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: tunnel-test
spec:
  activeDeadlineSeconds: 7200
  restartPolicy: Never
  automountServiceAccountToken: false
  containers:
    - name: page
      image: busybox:1.37
      command: [sh, -c, "mkdir /tmp/www && echo 'The tunnel to the homelab works.' > /tmp/www/index.html && exec httpd -f -p 127.0.0.1:8080 -h /tmp/www"]
      resources:
        limits: {memory: 32Mi}
    - name: cloudflared
      image: cloudflare/cloudflared:2026.12.2
      args: [tunnel, --no-autoupdate, --url, "http://127.0.0.1:8080"]
      resources:
        limits: {memory: 128Mi}
YAML
    for _ in $(seq 60); do
      url="$(k -n "$NS" logs tunnel-test -c cloudflared 2>/dev/null | grep -o 'https://[a-z0-9-]*\.trycloudflare\.com' | head -1)" || true
      if [[ -n "$url" ]]; then
        echo "Open this from your phone on mobile data: $url"
        echo "Remove it afterwards: make tunnel-test-down"
        exit 0
      fi
      sleep 2
    done
    echo "No address after two minutes. Check the cloudflared logs in $NS." >&2
    exit 1
    ;;
  down) k delete namespace "$NS" --ignore-not-found ;;
  *) echo "usage: $0 up|down" >&2; exit 2 ;;
esac
