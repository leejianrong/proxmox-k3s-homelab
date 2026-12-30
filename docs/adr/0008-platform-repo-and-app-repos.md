# ADR-0008: This repo is the platform; app repos own their apps

- Status: Accepted
- Date: 2026-12-31

## Context
Each app has its own repo and its own team.

## Decision
This repo provides the cluster, shared services, a deploy guide and one Argo CD
entry per app. Manifests, images and data migration live with the app.

## Alternatives considered
| Option | Why not |
|---|---|
| All manifests here | Every app change would need a change in two repos |

## Consequences
The deploy guide is a contract. Changing it affects every app.
