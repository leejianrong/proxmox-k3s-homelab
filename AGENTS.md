# proxmox-k3s-homelab

The platform for a K3s homelab: cluster settings, Argo CD applications, security
rules and the docs site. App code and app manifests live in each app's own repo.
The repo is public.

## Commands

- `make` lists the targets.
- `make check` and `make scan` run what CI runs.
- `make docs` previews the docs site.

## Layout

| Path | Holds |
|---|---|
| `cluster/apps/` | One Argo CD Application per file |
| `cluster/security/` | Namespaces, quotas and network policies |
| `docs/site/` | The published docs. How-to steps are in `build/` and `operate/` |
| `docs/adr/` | Why things are the way they are |

## Rules

- `main` is protected. Work on a branch and open a pull request. Merging deploys,
  so ask before you merge. See `docs/site/operate/changes.md`.
- Never put a secret, token, key or kubeconfig in git or in command output.
- Do not run `sudo` or change Proxmox. Write the command and ask the user to run it.
- Use the context `k3s-homelab`. The default context on the workstation is a
  different cluster.

## Writing docs

- Plain words, short sentences, sentence case headings, no em-dashes.
- Reference steps only: no status labels. Check a step on the real cluster before
  you write it.
- Label each command block with where it runs, as in
  `{ .bash .workstation title="workstation" }`.
- Make each page work on its own: say what is needed first and what output to expect.
- A new page needs an entry in `nav` in `zensical.toml`. `llms.txt` picks up pages
  in the four section folders by itself.
