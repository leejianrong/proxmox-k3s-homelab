# ADR-0004: Public apps through Cloudflare Tunnel, everything else private

- Status: Accepted
- Date: 2026-12-31

## Context
The homelab sits behind two routers. `abangai.dev` already uses Cloudflare DNS.

## Decision
`cloudflared` runs in the cluster and sends chosen hostnames to Traefik. No router
ports are opened. Private apps and admin pages are reachable only from the home
network and over Tailscale.

## Alternatives considered
| Option | Why not |
|---|---|
| Port forwarding | Needs the upstream router and exposes the home address |
| A paid relay server | Monthly cost |

## Consequences
HTTPS ends at Cloudflare, which can see the traffic. Its limits and terms apply.
