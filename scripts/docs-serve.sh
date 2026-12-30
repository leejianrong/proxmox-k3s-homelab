#!/usr/bin/env bash
# Serve the docs locally on a free port.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
port="$(python3 -I "$here/free-port.py" 8000)"
echo "Docs: http://localhost:$port/proxmox-k3s-homelab/  (Ctrl+C to stop)"
trap 'exit 0' INT TERM
uv run --frozen zensical serve --dev-addr "127.0.0.1:$port"
