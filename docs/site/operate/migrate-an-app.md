# Move an app to the homelab

Move an app from Fly.io, Neon or DigitalOcean onto the cluster. The old
deployment keeps running until the last step, so you can go back.

The examples use an app called `myapp`. Replace it with your app's name.

## Check before you move

| Question | Why it matters |
|---|---|
| Must people reach it from the internet? | The cluster is only reachable on the home network until public access is set up. Do not switch a public app over before then |
| Can you afford to lose its data? | Databases here have no scheduled backups yet. Keep the old database, or take your own dumps, until they do |
| Can it be down for a few minutes? | The app is stopped while the last copy of the data is made |
| Does it keep files on local disk, or use SQLite? | This page does not cover moving files |
| Which PostgreSQL version does it run? | The database here is version 17, which cannot read from a newer server. For a newer source, set a matching `imageName` in `database.yaml` before it is first deployed |

## What each part becomes

| Today | On the homelab |
|---|---|
| `fly.toml`, Compose service | `deploy/` in the app repo |
| Fly machine size, droplet size | Requests and limits in `deploy/app.yaml` |
| `internal_port`, Compose `ports` | `containerPort`, the probes and the network policy (the template uses 8080) |
| `[env]`, Compose `environment` | `env` in `deploy/app.yaml` |
| `fly secrets`, `.env` on the droplet | [Secrets](add-an-app.md#secrets) |
| `release_command`, migrations on start | An init container. It runs in every pod, so the migration must be safe to run twice |
| Neon, DigitalOcean or Compose PostgreSQL | A CloudNativePG database, `deploy/database.yaml` |
| Caddy or the Fly proxy | Traefik, through the Ingress |
| Object storage (R2, S3) | Stays where it is. Add an egress rule for it |

## 1. List what the app uses

Read names only, so that no secret is printed.

```bash { .workstation title="workstation" }
fly config show -a myapp                                  # Fly.io
fly secrets list -a myapp                                 # Fly.io, names only
ssh myapp-droplet 'cd /srv/myapp && docker compose config --services'   # droplet
```

Write down every setting, secret name, scheduled job, outside service and domain.

## 2. Deploy the app with no copies running

Follow [Add an app](add-an-app.md), with these changes:

- Add `database.yaml` to `kustomization.yaml`, and give the app `DATABASE_URL`
  from the Secret `myapp-db-app`, key `uri`.
- Add the egress rule from the app to the database that `database.yaml`
  describes, and one for each outside service.
- Set `replicas: 0`. The app must not touch the database before the data is in it.

Merge, then check that the database is ready.

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab -n myapp get cluster
```

The expected status is `Cluster in healthy state`.

## 3. Copy the database

Do this once as a rehearsal while the old app is still running, and again for
the switch. Each run replaces what the last one copied.

=== "Neon or a managed database"

    Use the direct connection string. On Neon, turn off **Connection pooling**
    so the host has no `-pooler` in it. A DigitalOcean managed database must
    also allow your home's public address.

    ```bash { .workstation title="workstation" }
    read -rs SOURCE_URL    # paste the connection string, then press Enter
    printf '%s\n' "$SOURCE_URL" |
      kubectl --context k3s-homelab -n myapp exec -i myapp-db-1 -c postgres -- sh -c '
        read -r url
        pg_dump -Fc "$url" |
          pg_restore -U postgres -d myapp --clean --if-exists \
            --no-owner --no-privileges --role=myapp --single-transaction'
    ```

=== "PostgreSQL in Compose on a droplet"

    Replace `myapp-droplet`, the folder, the service name, the user and the
    database with yours.

    ```bash { .workstation title="workstation" }
    ssh myapp-droplet 'cd /srv/myapp && docker compose exec -T postgres pg_dump -Fc -U myapp myapp' |
      kubectl --context k3s-homelab -n myapp exec -i myapp-db-1 -c postgres -- \
        pg_restore -U postgres -d myapp --clean --if-exists \
          --no-owner --no-privileges --role=myapp --single-transaction
    ```

If your database has more than one instance, run this against the primary,
shown by `kubectl -n myapp get cluster`. The copy is all or nothing: a run that
fails changes nothing.

### If it fails on an extension

Common extensions such as `pg_trgm` copy with no extra work. Others stop with
`permission denied to create extension`, because only the `postgres` user may
create them. Create each one once as `postgres`, then leave it out of the copy.
The examples use `pageinspect`.

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab -n myapp exec -i myapp-db-1 -c postgres -- \
  psql -U postgres -d myapp -c 'create extension pageinspect'
```

Save the dump inside the database pod. For a droplet, replace the first command
with your `ssh ... pg_dump` line, and redirect it into the same file with
`kubectl ... exec -i ... -- sh -c 'cat > /var/lib/postgresql/data/source.dump'`.

```bash { .workstation title="workstation" }
read -rs SOURCE_URL    # paste the connection string, then press Enter
printf '%s\n' "$SOURCE_URL" |
  kubectl --context k3s-homelab -n myapp exec -i myapp-db-1 -c postgres -- \
    sh -c 'read -r url; pg_dump -Fc "$url" > /var/lib/postgresql/data/source.dump'
```

Restore everything except that extension. For more than one, use
`grep -vwE 'first|second'`.

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab -n myapp exec -i myapp-db-1 -c postgres -- sh -c '
  cd /var/lib/postgresql/data
  pg_restore -l source.dump | grep -vw pageinspect > restore.list &&
  pg_restore -L restore.list -U postgres -d myapp --clean --if-exists \
    --no-owner --no-privileges --role=myapp --single-transaction source.dump &&
  rm source.dump restore.list'
```

If the error says an extension is not available, the database image does not
include it. The template uses a `minimal` image. Use a `standard` image for
`vector`, or a PostGIS image for `postgis`, by changing `imageName` in
`database.yaml`.

## 4. Compare the row counts

Run this query on both databases. The two results must match.

```sql
select table_name,
       (xpath('/row/c/text()',
          query_to_xml(format('select count(*) as c from public.%I', table_name),
                       false, true, '')))[1]::text as rows
from information_schema.tables
where table_schema = 'public' and table_type = 'BASE TABLE'
order by 1;
```

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab -n myapp exec -it myapp-db-1 -c postgres -- psql -U postgres -d myapp
```

## 5. Switch over

1. Stop the old app, so nothing new is written.

    ```bash { .workstation title="workstation" }
    fly scale count 0 -a myapp                                      # Fly.io
    ssh myapp-droplet 'cd /srv/myapp && docker compose stop app'    # droplet
    ```

2. Copy the database again (step 3) and compare the counts (step 4).
3. Set `replicas: 2` in the app repo and merge.
4. Open `http://myapp.home.arpa` on the home network. Sign in, read old data and
   save something new.
5. For a public app, point its domain at the homelab.

## Go back

Start the old app again and point the domain back.

```bash { .workstation title="workstation" }
fly scale count 1 -a myapp                                       # Fly.io
ssh myapp-droplet 'cd /srv/myapp && docker compose start app'    # droplet
```

Anything saved on the homelab after the switch stays on the homelab. Copy it
back before you rely on the old database again.

## Afterwards

Keep the old app and database until the new one has run for a week and you have
a backup you have restored once. Then delete them, so they stop costing money.
