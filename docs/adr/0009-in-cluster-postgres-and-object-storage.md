# ADR-0009: Postgres and object storage inside the cluster

- Status: Accepted (tools chosen by the agent)
- Date: 2026-12-31

## Context
Several apps need Postgres. trigram stores uploads. There is no budget for hosted services.

## Decision
CloudNativePG runs one database cluster per app, on local-path storage, with
backups to R2. Garage provides S3-compatible storage, installed when the first app
needs it.

## Alternatives considered
| Option | Why not |
|---|---|
| Neon and R2 for app data | Free limits, then bills |
| One hand-run Postgres | No managed backups or restore |
| MinIO | Community server is archived |
| Longhorn | No benefit on one physical disk |

## Consequences
A database is tied to one node. Large uploads are too big for free R2 backup, so
decide what is worth backing up per app.

## Update, 2027-01-01: object storage is R2 for now
trigram uses Cloudflare R2, so there is no storage service to run and visitors'
downloads stay off the home connection. Garage waits until the homelab has a NAS,
and apps move to it then, so they keep to the plain S3 interface.

R2 is free up to 10 GB across the whole account, backups included, and charges
per GB above that. Its keys work from anywhere: they stay in Dopbase, never git.
