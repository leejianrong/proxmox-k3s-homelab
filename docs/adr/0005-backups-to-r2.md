# ADR-0005: Back up data, not machines, to Cloudflare R2

- Status: Accepted
- Date: 2026-12-31

## Context
One disk holds everything. The budget is zero. R2 gives 10 GB of Standard storage
free each month and bills anything above it.

## Decision
Encrypt before upload. Back up databases, the K3s datastore and token, and the
Sealed Secrets key. Do not upload VM disks: rebuild nodes from the docs. Prune old
copies and alert at 8 GB across the whole account.

## Alternatives considered
| Option | Why not |
|---|---|
| Backblaze B2 | Cheaper per GB, but a second provider to manage |
| NAS at home | Not off-site, and not owned yet. A possible second copy later |
| Proxmox VM backups to R2 | Too large for the free tier |

## Consequences
A full rebuild takes manual time. Free use depends on staying under the limit.
