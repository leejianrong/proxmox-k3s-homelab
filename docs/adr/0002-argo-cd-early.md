# ADR-0002: Argo CD, installed early

- Status: Accepted
- Date: 2026-12-31

## Context
The docs must match what runs, and several app teams will deploy.

## Decision
Install Argo CD right after the first app. Everything after it is applied from git.

## Alternatives considered
| Option | Why not |
|---|---|
| Manual `helm` and `kubectl` | The repo drifts from the cluster |
| Argo CD at the end | Every component would be installed twice |

## Consequences
More to learn at the start and more memory used. Argo CD itself stays private.
