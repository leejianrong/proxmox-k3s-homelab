# proxmox-k3s-homelab

A three-node K3s cluster on one Proxmox machine, set up to run my own web apps
without monthly cloud bills. This repo holds the configuration, the scripts and
the step-by-step notes to build it again.

**Status:** the cluster is running. Remote access, GitOps, monitoring, backups
and public access are still to do. The docs site is not live yet.

| Node | Address | Size |
|---|---|---|
| `k3s-server-01` (control plane) | 192.168.8.20 | 2 vCPU, 4 GB, 64 GB |
| `k3s-worker-01` | 192.168.8.30 | 4 vCPU, 8 GB, 128 GB |
| `k3s-worker-02` | 192.168.8.31 | 4 vCPU, 8 GB, 128 GB |

## Where things are

- [PLAN.md](PLAN.md): what is being built and why
- [SLICES.md](SLICES.md): the order of work
- [docs/adr/](docs/adr/): decisions and the options rejected
- [docs/site/](docs/site/): the step-by-step reference
- [scripts/](scripts/): helper scripts
- [config/](config/): configuration used on the nodes

## Checks

Turn on the pre-push checks once per clone:

```bash
git config core.hooksPath .githooks
```

`scripts/check.sh` runs the same checks by hand.

## License

MIT
