# Add an app

Each app keeps its own manifests in its own repo. This repo says which repo may
deploy where, and how much of the cluster it may use. Start from the files in
[`templates/app/`](https://github.com/leejianrong/proxmox-k3s-homelab/tree/main/templates/app).

## What the app must do

| Need | Rule |
|---|---|
| Image | On GHCR, set to public, tagged with a version, never `latest` |
| User | Runs as a numbered non-root user with a read-only root filesystem. Write only to `/tmp` or a volume |
| Health | Answers `/healthz` without logging in |
| Logs | Written to standard output |
| Resources | Every container sets memory and CPU requests and a memory limit |
| Network | Lists what may connect in and what it calls |

Pod security is set to `restricted`, so a pod that breaks the user rules is
refused.

## In the app repo

1. Copy `templates/app/repo/` into the repo and replace `myapp` with the app name.
2. Push a tag such as `v0.1.0`. The workflow builds, scans and publishes the image.
3. On GitHub, open **Packages**, choose the image and change its visibility to
   public.

The template starts with no database. `deploy/database.yaml` explains how to add
one.

## In this repo

```bash { .workstation title="workstation" }
git switch -c add-myapp
scripts/new-app.sh myapp https://github.com/leejianrong/myapp
```

Check the limits in `cluster/security/myapp.yaml` against what the app asks for,
including the extra pod that runs during an update. Open a pull request as in
[Make a change](changes.md). Merging it deploys the app.

If the app keeps its manifests somewhere other than `deploy/`, or uses Helm, edit
the `source` in `cluster/apps/myapp.yaml`.
[Trigram's](https://github.com/leejianrong/proxmox-k3s-homelab/blob/main/cluster/apps/trigram.yaml)
uses Helm.

## Secrets

| Value | Where it lives | How it gets to the cluster |
|---|---|---|
| Database password | Only in the cluster | CloudNativePG makes `myapp-db-app` |
| Used only inside the cluster | Git, sealed | [Sealed Secrets](../build/sealed-secrets.md) |
| Works from the internet (bots, storage keys, webhooks) | Dopbase | A script, such as `scripts/trigram-secrets.sh` |

Never put a plain Secret in git. The checks refuse it.

## Name on the home network

Add `myapp.home.arpa` to the router, as in
[Deploy the first app](../build/first-app.md#give-it-a-name-on-the-home-network).

## Logs and dashboards

Logs reach Grafana with no setup. Search for `{namespace="myapp"}`. CPU and
memory show in the Kubernetes dashboards. For the app's own metrics, add a
PodMonitor to `cluster/monitoring/targets.yaml` and let the `monitoring`
namespace reach the metrics port.
