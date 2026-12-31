# ADR-0003: Sealed Secrets for secrets in a public repo

- Status: Accepted (default chosen by the agent)
- Date: 2026-12-31

## Context
GitOps needs secrets in git, and this repo is public.

## Decision
Commit only SealedSecret objects. The controller in the cluster decrypts them.
Keep a copy of the controller's private key in Dopbase, and an encrypted
Dopbase backup off this PC.

## Alternatives considered
| Option | Why not |
|---|---|
| SOPS with age | Argo CD needs an extra plugin |
| External secrets service | Another account or service to run |

## Consequences
Losing the key means creating every secret again. Ciphertext is public for good,
so a leaked key means rotating every secret.

## Rotation
Every three months. First one due by 2027-03-31.

1. Change each secret's value where it comes from (app, bot, cloud account).
2. Make a new sealing key: set `keycutofftime` in
   `cluster/sealed-secrets/values.yaml` to the current time and push.
   Automatic renewal stays off, so a new key only appears when a backup follows.
3. Seal the new values with the new key and push.
4. `make sealed-key-backup`, then `make sealed-key-check`.
5. Once no file in git uses the old key, delete it from the cluster and back up
   again.

Step 1 is the one that protects: old ciphertext stays in git history, and a new
key does nothing for it. Steps 2 and 5 have not been run yet.

## Post-quantum
Sealed Secrets 0.41.2 uses RSA-OAEP (4096-bit) with AES-256-GCM, and RSA is not
safe against a large quantum computer. The goal is a post-quantum key at the
first rotation.

- If upstream has released it (pull request 2111, ML-KEM-768 with RSA), upgrade
  and use it. All secrets must then be sealed again.
- If not, decide then: wait, or move to SOPS with age, which has post-quantum
  keys but needs an Argo CD plugin. Do not run an unmerged build.


## What goes in git
Anything committed here can be read by whoever breaks the key, at any later time.

- **Sealed in git:** values that only work inside the cluster, such as database
  passwords and an app's own codes.
- **Dopbase and a script, never git:** values that work from the internet, such as
  the Cloudflare Tunnel token, R2 keys, bot tokens, webhooks and paid service
  keys.

Give every token the fewest permissions it can have. Keep one backup copy that the
R2 keys cannot delete.
