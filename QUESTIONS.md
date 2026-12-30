# Questions

Statuses: `DECIDED` (owner answered) · `ASSUMED` (default taken, correct it if
wrong) · `DEFERRED` (not needed this milestone).

## Open forks

None.

## Register

| ID | Question | Status | Answer or default | Landed |
|----|----------|--------|-------------------|--------|
| F17 | Docs design | DECIDED | Mock-up approved; no status labels; tabs Home, Build, Operate, Concepts; no decisions page | PLAN |
| F18 | Agent access to nodes | DECIDED | Limited SSH user and read-only kubectl | PLAN |
| F1 | Public or private repo? | DECIDED | Public, scrubbed before commit | PLAN R7 |
| F2 | Commit chat transcripts? | DECIDED | No; `archive/` is gitignored | PLAN |
| F3 | Site purpose | DECIDED | Reference to follow step by step | ADR-0007 |
| F4 | Who writes? | DECIDED | Agent, in simple technical English | PLAN |
| F5 | Look and feel | DECIDED | Agent proposes it in a mock-up first | SLICES V1 |
| F6 | Scope | DECIDED | Up to public apps, secured and observable | PLAN |
| F7 | K3s on the workstation | DECIDED | Deliberate; leave it alone | PLAN |
| F9 | Apps | DECIDED | pandan, kaya, semula, examsmith, selesa, trigram, youtube-music, abangai.dev | PLAN |
| F10 | Alert destination | DECIDED | Telegram and/or Slack | ADR-0006 |
| F11 | Backup storage | DECIDED | R2, avoiding any charge | ADR-0005 |
| F12 | GitOps timing | DECIDED | Argo CD early | ADR-0002 |
| F13 | Who runs commands | DECIDED | Agent: files and read-only checks. Owner: sudo and Proxmox | PLAN |
| F14 | Public and private apps | DECIDED | pandan, kaya, examsmith, selesa, trigram public; semula, youtube-music private | PLAN |
| F15 | Who moves the apps | DECIDED | App teams, not this project | ADR-0008 |
| F16 | trigram on the homelab | DECIDED | Yes; its team ports it | PLAN |
| F8 | Domain | ASSUMED | `abangai.dev` subdomains | ADR-0004 |
| Q1 | Scripts | ASSUMED | Read-only health and cluster checks; Bash | SLICES V2 |
| Q2 | Secrets tool | ASSUMED | Sealed Secrets | ADR-0003 |
| Q3 | Database and object storage | ASSUMED | CloudNativePG and Garage | ADR-0009 |
| Q4 | Branching | ASSUMED | `main`, direct pushes while solo, CI on every push | PLAN |
| Q5 | Bad input or failed build | ASSUMED | CI fails; live site and cluster stay as they are | ADR-0007 |
| Q6 | Upgrades and versions | ASSUMED | Every component pinned in git; upgrades are commits | ADR-0002 |
| Q7 | Data shape changes | ASSUMED | App teams own their migrations | ADR-0008 |
| Q8 | Two writers to the cluster | ASSUMED | Argo CD corrects manual changes | ADR-0002 |
| Q9 | Staging on the workstation | DEFERRED | After public apps work | n/a |
| Q10 | Ansible and OpenTofu | DEFERRED | Later | n/a |

## Coverage

| Category | Covered by |
|---|---|
| Users and actors | PLAN |
| Scope | F6, F15 |
| Data model and identity | Nodes, namespaces and hostnames; no app data model here |
| State and storage | ADR-0005, ADR-0009 |
| Concurrency and conflict | Q8 |
| Interfaces and contracts | ADR-0008 |
| Failure behaviour | Q5, ADR-0006 |
| External dependencies | ADR-0004, 0005, 0006, 0009 |
| Runtime and deployment | ADR-0001, 0002 |
| Measurable success | SLICES end-to-end tests |
| Security and secrets | ADR-0003, F1 |
| Versioning and migration | Q6, Q7 |
