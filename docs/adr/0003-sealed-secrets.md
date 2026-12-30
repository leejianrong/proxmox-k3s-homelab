# ADR-0003: Sealed Secrets for secrets in a public repo

- Status: Accepted (default chosen by the agent)
- Date: 2026-12-31

## Context
GitOps needs secrets in git, and this repo is public.

## Decision
Commit only SealedSecret objects. The controller in the cluster decrypts them.
Back up the controller's private key, encrypted, off the machine.

## Alternatives considered
| Option | Why not |
|---|---|
| SOPS with age | Argo CD needs an extra plugin |
| External secrets service | Another account or service to run |

## Consequences
Losing the key means creating every secret again. Ciphertext is public for good,
so a leaked key means rotating every secret.
