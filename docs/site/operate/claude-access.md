# Limited access for the Claude Code agent

The agent gets its own SSH key, a `claude` user with no `sudo` on each node, and
a `kubectl` login that can read the cluster but not Secrets. It gets no access to
Proxmox.

## Set it up

Run on the workstation, from the repo root:

```bash { .workstation title="workstation" }
scripts/claude-access.sh setup
```

## Check it

```bash { .workstation title="workstation" }
ssh claude-k3s-server-01 'id; systemctl is-active k3s'
kubectl --kubeconfig ~/.kube/claude-homelab get nodes
kubectl --kubeconfig ~/.kube/claude-homelab auth can-i get secrets -A
```

Expect the `claude` user in its own group and `systemd-journal` only, three `Ready` nodes, and `no` for the last command.

## Limits

- The key has no passphrase. Any program running as your user can use it.
- The key works only from the workstation's address. Reserve that address on the
  router, and run `setup` again if it changes.
- This limits what the key can do. It does not sandbox the agent, which runs as
  your user on the workstation.

## Remove it

```bash { .workstation title="workstation" }
scripts/claude-access.sh remove
```
