# ADR-0006: Prometheus, Grafana and Loki, with a check from outside

- Status: Accepted
- Date: 2026-12-31

## Context
I need to see app health and cluster health, and hear when the machine is off.

## Decision
kube-prometheus-stack for metrics and alerts, Loki with Alloy for logs, alerts to
Telegram or Slack. A free external heartbeat service alerts when pings stop.

## Alternatives considered
| Option | Why not |
|---|---|
| Hosted monitoring | Limits or cost, and app data leaves home |
| Only in-cluster alerts | Silent when the whole machine is down |

## Consequences
This is likely the largest memory user. Set short retention and resource limits.
