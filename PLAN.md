# Proxmox K3s homelab: plan

Status: agreed · Milestone: public apps, secured and observable

## Problem

I run several web apps on paid cloud services. I have a PC that can host them.
The K3s cluster on it is running, but it cannot yet serve an app to the public,
tell me when something breaks, or survive a disk failure. The setup steps live
in chat transcripts that I could not follow again.

## Solution

A platform on the homelab that my app projects can deploy to by committing to
git, with public access, metrics, logs, alerts and tested backups. A docs site
records every step so that I can rebuild it from nothing.

## Users and actors

1. Me, rebuilding or repairing the cluster months later.
2. App teams (me and a Claude Code agent in each app repo), deploying to it.
3. Other people learning from the docs.

The first reader wins: the docs are a reference to follow, not a diary.

## Scope

**In this milestone**

- Reference docs on GitHub Pages
- Remote `kubectl` and Helm
- Argo CD, encrypted secrets, Postgres and object storage
- Metrics, logs, alerts, security baseline, backups and a restore test
- Public access on `abangai.dev` subdomains
- A deploy guide and pipeline template for app teams

**Out**

- Moving or porting the apps. Each app team does its own.
- A second physical host, high availability, etcd, Longhorn, MetalLB.
- Ansible and OpenTofu. Later.
- A staging environment on the workstation's own K3s. Later; do not touch it.

## Requirements

| ID | Requirement | Status |
|----|-------------|--------|
| R0 | Apps run on the homelab and are reachable from the internet | Core goal |
| R1 | The docs let me rebuild the setup step by step | Must-have |
| R2 | What runs in the cluster is described in git | Must-have |
| R3 | I am told when an app, a node or the whole machine is down | Must-have |
| R4 | App data survives loss of the Proxmox disk | Must-have |
| R5 | No monthly cloud bill | Must-have |
| R6 | Admin interfaces and private apps are not on the public internet | Must-have |
| R7 | No secret or private network detail is published | Must-have |

## Apps

| App | Access | Needs |
|---|---|---|
| pandan, kaya, examsmith | Public | Postgres |
| selesa | Public when ready | Static or small server |
| trigram | Public | Its team must replace Workers, D1 and R2; needs a database and object storage |
| semula, youtube-music | Private | Reachable from home network and Tailscale only |
| abangai.dev landing page | Stays where it is | None |

## Shape

| Part | Mechanism | ADR |
|------|-----------|-----|
| S1 | K3s: one server on SQLite, two agents, on Proxmox VMs | 0001 |
| S2 | Argo CD applies platform and app manifests from git | 0002 |
| S3 | Sealed Secrets: only ciphertext in git | 0003 |
| S4 | Cloudflare Tunnel to Traefik for public apps | 0004 |
| S5 | Encrypted backups of data to R2, inside the free tier | 0005 |
| S6 | Prometheus, Grafana, Loki, alerts to Telegram or Slack, outside check | 0006 |
| S7 | Zensical reference site on GitHub Pages | 0007 |
| S8 | This repo is the platform; app repos own their manifests | 0008 |
| S9 | Postgres by operator and S3-compatible storage inside the cluster | 0009 |

## Implementation decisions

- Layout: `docs/site/` (site), `docs/adr/` (decisions), `config/` (node files), `cluster/` (what Argo CD
  applies), `scripts/` (checks), `archive/` (private, not in git).
- Scripts are Bash with `set -euo pipefail` and pass shellcheck.
- `kubectl` contexts are `k3s-homelab` and `k3s-local`. The homelab is never
  the silent default.
- I write the files and run read-only checks through a
  limited login (no `sudo`, no Secrets, no Proxmox). The owner runs anything that needs
  `sudo` or changes Proxmox. I apply cluster changes the owner approves.
- Docs use simple technical English and have no status labels. Steps are checked
  on the real cluster before they are written.
- The site has Home, Build, Operate and Concepts. Concepts stays empty until the
  owner asks for topics. Its source is `docs/site/`; decision records stay out.

## Testing approach

Test from outside the thing being tested: a script or a person checks what the
cluster does. CI checks the docs build, shell scripts, manifests and secrets.

## Assumed defaults

| ID | Assumed | Cost if wrong |
|----|---------|---------------|
| A1 | Sealed Secrets over SOPS | A day to re-encrypt |
| A2 | CloudNativePG for Postgres, Garage for object storage | Days, if apps already hold data |
| A3 | The worker RAM (16 GB) fits the platform and these apps | Move monitoring, cut retention or add hardware |

## Open risks

| Risk | Revealed in |
|---|---|
| The home network blocks or drops the tunnel | V2 |
| RAM runs short with monitoring and several apps | V6 |
| Postgres backup tools and R2 do not agree | V5 |
| Cloudflare upload size and terms limit trigram's 3D files (check before building) | V8 |
| One machine, one disk, one power supply, one internet link | Accepted |
| R2 has no spending cap, so passing 10 GB is billed | V7 |
