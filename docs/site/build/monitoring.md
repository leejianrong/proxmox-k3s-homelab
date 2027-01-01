# Monitoring

Prometheus collects metrics, Loki stores logs, and Grafana shows both. Argo CD
installs them from the `prometheus`, `loki`, `alloy` and `monitoring-config`
entries in `cluster/apps/`. Both keep one week of data.

## Open Grafana

Run each in its own terminal:

```bash
make grafana
make grafana-password
```

Sign in as `admin`. Start with the dashboards under **Kubernetes / Compute
Resources**.

## Search logs

In **Explore**, choose the Loki data source and enter a query:

```text
{namespace="guestbook"}
```

Logs of a deleted pod stay searchable for a week.

## Add an app

- **Logs:** nothing to do. Every pod's output is collected.
- **Metrics:** add a `PodMonitor` to `cluster/monitoring/targets.yaml`, and let
  the app's network policy accept the `monitoring` namespace.
- **Postgres:** CNPG databases are found automatically. Their network policy must
  accept `monitoring` on port 9187.

## Layout

| Part | Runs on |
|---|---|
| Prometheus, Grafana, Loki, Alertmanager | the workers, not the control node |
| node-exporter, one per node | every node, in its own `node-exporter` namespace |

After installing, memory use was 64% on the control node (46% before) and 16% to
21% on the workers.

Alerts are not sent anywhere yet.
