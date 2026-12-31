# From git to the cluster

Git holds what the cluster should look like. Argo CD runs inside the cluster, keeps
reading git and makes the cluster match. This way of working is called GitOps.

## Where each part runs

```mermaid
flowchart LR
  subgraph PC[Your PC]
    edit[git, make, kubectl]
  end
  subgraph GH[GitHub]
    platform[proxmox-k3s-homelab]
    app[guestbook repo]
    registry[GHCR, built images]
  end
  subgraph K3S[K3s cluster on Proxmox]
    argo[Argo CD]
    sealed[Sealed Secrets controller]
    apps[guestbook, Headlamp]
  end
  edit -- push --> platform
  edit -- push --> app
  argo -- reads --> platform
  argo -- reads --> app
  argo -- applies --> sealed
  argo -- applies --> apps
  apps -- pull images --> registry
```

The arrows to GitHub all start at your PC or the cluster. GitHub never connects in,
so the cluster needs no open port for this.

## How a change gets in

```mermaid
flowchart TD
  a[Edit and commit] -->|pull request with passing checks| b[main branch on GitHub]
  b -->|Argo CD asks every few minutes| c[Argo CD compares git with the cluster]
  c -->|applies what differs| d[Cluster matches git]
```

It works the other way too. If you change a managed object by hand, for example by
scaling a Deployment, Argo CD puts it back to what git says.

Argo CD does not look at check results. It is GitHub that keeps a failing change
out: `main` only takes a pull request whose checks have passed. See
[Make a change](../operate/changes.md).

## How Argo CD knows what to run

```mermaid
flowchart TD
  root[cluster/root.yaml, applied once by hand] --> dir[cluster/apps/]
  dir --> g[guestbook.yaml: files in the guestbook repo]
  dir --> h[headlamp.yaml: a Helm chart and our settings]
  dir --> s[sealed-secrets.yaml: a Helm chart and our settings]
```

To add an app, add a file to `cluster/apps/`, add the app to
`cluster/apps/project-apps.yaml` and push. That file limits each app repo to its
own namespace, so a bad commit there cannot change the rest of the cluster.

## Releasing a new app version

The app repo owns the version number. A tag builds the image, and a second change
deploys it.

```mermaid
sequenceDiagram
  participant You
  participant GitHub
  participant GHCR
  participant Argo as Argo CD
  You->>GitHub: push tag v0.3.0
  GitHub->>GHCR: build and store image 0.3.0
  Note over GHCR: nothing is deployed yet
  You->>GitHub: set newTag to 0.3.0 and push
  Argo->>GitHub: reads the change
  Argo->>Argo: replaces pods one at a time
  Note over Argo,GHCR: the nodes pull image 0.3.0
```

## What is not managed by Argo CD

| Thing | How it changes |
|---|---|
| Argo CD itself | `make argocd-install` |
| Guestbook passwords | Created by hand in the cluster |
| Virtual machines and K3s | By you, on Proxmox and the nodes |
