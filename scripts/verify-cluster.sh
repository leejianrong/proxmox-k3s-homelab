#!/usr/bin/env bash
# Check that nodes are Ready, and that DNS and pod traffic work from every node.
# Makes a temporary namespace with one small pod per node, then deletes it.
set -euo pipefail
export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}"
CONTEXT="${CONTEXT:-k3s-homelab}"
NS="verify-$$-$RANDOM"
k() { kubectl --context "$CONTEXT" "$@"; }
kn() { k -n "$NS" "$@"; }
bad=0
fail() { echo "FAIL  $*"; bad=1; }

nodes="$(k get nodes --no-headers)"
while read -r name status _; do
  if [[ "$status" == Ready ]]; then echo "ok    $name is Ready"; else fail "$name is $status"; fi
done <<<"$nodes"

trap 'k delete namespace "$NS" --ignore-not-found --wait=false >/dev/null' EXIT
trap 'exit 130' INT TERM
k create namespace "$NS" >/dev/null
kn apply -f - >/dev/null <<'YAML'
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: probe
spec:
  selector:
    matchLabels: {app: probe}
  template:
    metadata:
      labels: {app: probe}
    spec:
      automountServiceAccountToken: false
      terminationGracePeriodSeconds: 1
      tolerations:
        - operator: Exists
      containers:
        - name: probe
          image: busybox:1.37
          command: [sh, -c, "mkdir /tmp/www && echo ok > /tmp/www/index.html && exec httpd -f -p 8080 -h /tmp/www"]
          resources:
            requests: {cpu: 5m, memory: 8Mi}
            limits: {memory: 32Mi}
YAML
if ! kn rollout status daemonset/probe --timeout=120s >/dev/null; then
  fail "the test pods did not start on every node"
fi

pods="$(kn get pods -l app=probe -o jsonpath='{range .items[*]}{.metadata.name} {.spec.nodeName} {.status.podIP}{"\n"}{end}')"
while read -r pod node _; do
  if kn exec "$pod" -- nslookup kubernetes.default.svc.cluster.local </dev/null >/dev/null 2>&1; then
    echo "ok    DNS from $node"
  else
    fail "DNS from $node"
  fi
  while read -r _ other ip; do
    [[ "$other" == "$node" || -z "$ip" ]] && continue
    if kn exec "$pod" -- wget -q -T 5 -O /dev/null "http://$ip:8080/" </dev/null 2>/dev/null; then
      echo "ok    $node reaches a pod on $other"
    else
      fail "$node cannot reach a pod on $other"
    fi
  done <<<"$pods"
done <<<"$pods"

exit "$bad"
