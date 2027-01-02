# Postgres with CloudNativePG

CloudNativePG (CNPG) runs Postgres in the cluster. One operator is shared, and
each app gets its own database cluster.

Argo CD installs the operator from `cluster/apps/cloudnative-pg.yaml`. An app
that needs a database ships its own `Cluster` in its repo, and Argo CD applies it
with the app.

## Try it

This makes a throwaway database with two copies. Save it as `/tmp/pg-try.yaml`:

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: pg-try
---
apiVersion: postgresql.cnpg.io/v1
kind: Cluster
metadata:
  name: demo
  namespace: pg-try
spec:
  instances: 2
  imageName: ghcr.io/cloudnative-pg/postgresql:18.7-202612280809-minimal-trixie@sha256:f438b123b736732a3632dd6475336f28f5ba6f0ae947f0a857d554b03d4d980d
  storage:
    size: 2Gi
    storageClass: local-path
  resources:
    requests: {cpu: 100m, memory: 256Mi}
    limits: {memory: 512Mi}
  affinity:
    podAntiAffinityType: required
```

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab apply -f /tmp/pg-try.yaml
kubectl --context k3s-homelab -n pg-try wait cluster.postgresql.cnpg.io/demo --for=condition=Ready --timeout=5m
kubectl --context k3s-homelab -n pg-try get pods -o wide -L cnpg.io/instanceRole
```

There should be two ready instances, on different nodes: one `primary` and one
`replica`.

## Connect from an app

CNPG makes these in the database's namespace:

| Object | What it is |
|---|---|
| Service `demo-rw` | The primary. Use this one |
| Service `demo-ro` | The replica, read only |
| Secret `demo-app` | User name, password and connection string (`uri`) |

The names start with the `Cluster` name. Add a network policy so that only the
app, the operator and Prometheus can connect.

## Prove data survives a failure

Write a row:

```bash
primary() {
  kubectl --context k3s-homelab -n pg-try get cluster.postgresql.cnpg.io demo \
    -o jsonpath='{.status.currentPrimary}'
}
sql() {
  kubectl --context k3s-homelab -n pg-try exec "$(primary)" -c postgres -- \
    psql -d app -tAc "$1"
}
sql "set role app; create table if not exists proof (note text); insert into proof values ('still here')"
```

Delete the primary, then read the row again:

```bash
kubectl --context k3s-homelab -n pg-try delete pod "$(primary)"
sql "select note from proof"
```

The replica becomes the primary. In one test, writes worked again after 4 seconds.

Remove it all, including its data:

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab delete namespace pg-try
```

## Limits

- Storage is on the node's own disk, so each instance stays on its node.
- Two instances protect against a node failing, not against deleted data or the
  loss of the Proxmox host. That needs backups.
