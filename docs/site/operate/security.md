# Cluster security rules

What each namespace may do, and where the rules do not reach. The files are in
`cluster/security/`, plus the network rules each app ships in its own repo.

## Pod security

Every namespace enforces the `restricted` level, which refuses root, extra
privileges and host access. The exceptions:

| Namespace | Level | Why |
|---|---|---|
| `node-exporter` | `privileged` | It reads the host's disks and network |
| `kube-system`, `kube-public`, `kube-node-lease` | none set | K3s's own parts |

## Limits

Each namespace has a ceiling on memory, CPU and pods, and default limits for
containers that set none. `kube-system` has neither, so that the cluster's own
parts are never refused.

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab get resourcequota -A
```

## Network rules

| Namespace | Who may connect in |
|---|---|
| App namespaces | Traefik, and the monitoring namespace for metrics |
| `monitoring` | Data stores and collectors: only the same namespace. The operator: anyone |
| `db-demo` | The same namespace, the database operator, Prometheus |
| `cnpg-system` | The webhook port: anyone. Metrics: monitoring |
| `argocd` | The chart's rules. The web server and metrics ports are open inside the cluster |
| `headlamp`, `default` | Nothing |

`kubectl port-forward` is not affected by these rules.

Not covered:

- Most pods may connect **out** to anywhere. An app limits that in its own repo.
- `kube-system` has no rules.
- `node-exporter` uses the node's network, where these rules do not apply.

## Who can read every Secret

Anything listed here can read every password in the cluster, so treat a change to
it with care.

| Account | Why it needs it |
|---|---|
| The cluster administrator | Manages the cluster |
| Argo CD (controller and server) | Applies and shows what is in git |
| Sealed Secrets controller | Writes the Secrets it opens |
| CloudNativePG operator | Manages database passwords and certificates |
| Prometheus operator | The chart's default, to build Prometheus settings |
| Traefik | Reads TLS certificates |
| K3s's own controllers and chart installer | Part of K3s |

The `claude` login and the Headlamp viewer cannot read Secrets. List the role
bindings again after adding anything to the cluster:

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab get clusterrolebindings -o wide
```
