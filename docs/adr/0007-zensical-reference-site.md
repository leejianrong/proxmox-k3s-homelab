# ADR-0007: A reference-first Zensical site on GitHub Pages

- Status: Accepted
- Date: 2026-12-31

## Context
The main use is following the steps again later.

## Decision
Build with Zensical, pinned with `uv`, and deploy to GitHub Pages from GitHub
Actions, from `docs/site/`, because Zensical publishes everything under its
source folder. Tabs are Home, Build, Operate and Concepts. Pages follow the build order. A broken build leaves the old site up.

## Alternatives considered
| Option | Why not |
|---|---|
| A journal or blog | Hard to follow as instructions |
| Self-hosting the docs | The docs are needed most when the cluster is down |

## Consequences
Pages must be updated when the setup changes. The look is chosen from a mock-up first.
