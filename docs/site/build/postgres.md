# Postgres with CloudNativePG

CloudNativePG (CNPG) runs Postgres in the cluster. One operator is shared, and
each app gets its own database cluster.

Argo CD installs the operator from `cluster/apps/cloudnative-pg.yaml` and a sample
database from `cluster/postgres-demo/`.

## Check it

```bash
kubectl --context k3s-homelab -n db-demo get cluster.postgresql.cnpg.io demo
kubectl --context k3s-homelab -n db-demo get pods -o wide -L cnpg.io/instanceRole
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

The network policy lets only that namespace and the operator connect.

## Prove data survives a failure

Write a row:

```bash
primary() {
  kubectl --context k3s-homelab -n db-demo get cluster.postgresql.cnpg.io demo \
    -o jsonpath='{.status.currentPrimary}'
}
sql() {
  kubectl --context k3s-homelab -n db-demo exec "$(primary)" -c postgres -- \
    psql -d app -tAc "$1"
}
sql "set role app; create table if not exists proof (note text); insert into proof values ('still here')"
```

Delete the primary, then read the row again:

```bash
kubectl --context k3s-homelab -n db-demo delete pod "$(primary)"
sql "select note from proof"
```

The replica becomes the primary. In one test, writes worked again after 4 seconds.

## Limits

- Storage is on the node's own disk, so each instance stays on its node.
- Two instances protect against a node failing, not against deleted data or the
  loss of the Proxmox host. That needs backups.
