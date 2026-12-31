#!/usr/bin/env bash
# Check each node over SSH. Exits non-zero if any check fails. No sudo needed.
set -uo pipefail
read -r -a nodes <<<"${NODES:-k3s-server-01 k3s-worker-01 k3s-worker-02}"
bad=0

for node in "${nodes[@]}"; do
  if ! report="$(ssh -o ConnectTimeout=8 "$node" bash -s <<'REMOTE'
disk=$(df --output=pcent / | tail -1 | tr -dc 0-9)
[ "$disk" -lt 80 ] || echo "disk is ${disk}% full"
mem=$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf "%d", a*100/t}' /proc/meminfo)
[ "$mem" -ge 10 ] || echo "only ${mem}% memory free"
[ -z "$(systemctl --failed --no-legend)" ] || echo "some systemd units failed"
systemctl is-active --quiet k3s || systemctl is-active --quiet k3s-agent || echo "K3s is not running"
[ "$(timedatectl show -p NTPSynchronized --value)" = yes ] || echo "clock is not synchronised"
[ ! -f /var/run/reboot-required ] || echo "a reboot is pending"
REMOTE
  )"; then
    report="cannot connect over SSH"
  fi
  if [[ -z "$report" ]]; then
    echo "ok    $node"
  else
    bad=1
    while IFS= read -r line; do echo "FAIL  $node: $line"; done <<<"$report"
  fi
done
exit "$bad"
