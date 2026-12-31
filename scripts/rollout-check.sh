#!/usr/bin/env bash
# Send requests to an app for a while and count the failures.
#   scripts/rollout-check.sh URL [seconds]
# Run it, then update the app from another terminal.
set -uo pipefail
url="${1:?usage: $0 URL [seconds]}"
seconds="${2:-90}"
total=0 bad=0
end=$((SECONDS + seconds))
trap 'end=0' INT TERM
echo "Requesting $url for ${seconds}s (Ctrl+C to stop early)"
while ((SECONDS < end)); do
  code="$(curl -s -o /dev/null -m 5 -w '%{http_code}' "$url")"
  total=$((total + 1))
  if [[ "$code" != 200 ]]; then
    bad=$((bad + 1))
    echo "$(date +%T) failed: $code"
  fi
  sleep 0.1
done
echo "$total requests, $bad failed"
((total > 0 && bad == 0))
