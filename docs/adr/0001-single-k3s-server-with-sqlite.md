# ADR-0001: One K3s server on SQLite with two agents

- Status: Accepted (already built)
- Date: 2026-12-31

## Context
There is one physical machine, so more control-plane nodes add no real availability.

## Decision
Run one schedulable K3s server with SQLite and two agents, each a Proxmox VM.

## Alternatives considered
| Option | Why not |
|---|---|
| Embedded etcd | More memory and disk writes for no gain on one host |
| K3s in LXC or on Proxmox directly | Weaker isolation and more special cases |

## Consequences
Losing the server VM stops the control plane. Adding hosts later needs a conversion to etcd.
