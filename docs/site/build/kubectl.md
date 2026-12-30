# Remote kubectl

This page lets you manage the homelab cluster from the workstation.

The workstation on this setup also runs its own K3s. The two clusters get the
context names `k3s-local` and `k3s-homelab`, and `k3s-local` stays the default.
A command reaches the homelab only when you ask for it.

## Add the homelab context

Run from the repo root:

```bash { .workstation title="workstation" }
scripts/kubeconfig-homelab.sh
```

The script copies the admin login from the server, renames it, merges it into
`~/.kube/config` and saves the old file as `config.bak`. It also sets
`KUBECONFIG` in `~/.bashrc`, because the `kubectl` that comes with K3s ignores
`~/.kube/config` without it.

!!! warning "This is the cluster admin login"

    Anyone who can read `~/.kube/config` controls the cluster. Keep it out of git
    and chat.

## Use it

Open a new terminal.

```bash { .workstation title="workstation" }
kubectl config get-contexts
kubectl --context k3s-homelab get nodes
```

`k3s-local` has the `*` mark, and the homelab shows three `Ready` nodes.
