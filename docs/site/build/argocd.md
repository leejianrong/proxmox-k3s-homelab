# Argo CD

Argo CD watches git and makes the cluster match it. A merged change is applied
within a few minutes, and a change made by hand is undone.

## Install it

Argo CD comes from its Helm chart, with the settings in
`cluster/argocd/values.yaml`. Run from the repo root:

```bash { .workstation title="workstation" }
make argocd-install
```

This also applies `cluster/root.yaml`. That is the only entry added by hand: it
tells Argo CD to read every file in `cluster/apps/`.

To change the settings of Argo CD itself, edit the values file and run the same
command again.

## Open it

```bash { .workstation title="workstation" }
make argocd
```

In a second terminal, get the password of the `admin` user:

```bash { .workstation title="workstation" }
make argocd-password
```

It is reachable only through this tunnel, so it is not on the network.

## What it manages

| Entry | Comes from |
|---|---|
| `guestbook` | `deploy/overlays/home` in the guestbook repo |
| `headlamp` | The Headlamp chart, with the files in `cluster/headlamp/` |

Secrets are not in git. You still make them by hand.

## Add an app

Put a file like `cluster/apps/guestbook.yaml` in `cluster/apps/` and push it.

## Check it

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab -n argocd get applications
```

Every entry should show `Synced` and `Healthy`.
