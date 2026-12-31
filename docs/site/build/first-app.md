# Deploy the first app

The first app is a [guestbook](https://github.com/leejianrong/guestbook). It runs
three copies with one PostgreSQL database, and opens at
`http://guestbook.home.arpa` on the home network.

## Give it a name on the home network

A name needs something to turn it into an IP address. Your devices ask the
router, so add the name there once. All apps share the node addresses, and
Traefik reads the name in each request to pick the app.

1. Open the router's admin page at `http://192.168.8.1` (GL.iNet).
2. Go to **Network**, then **DNS**, then **Edit Hosts**.
3. Add this line and apply:

```text
192.168.8.30 guestbook.home.arpa
```

Check it:

```bash { .workstation title="workstation" }
nslookup guestbook.home.arpa 192.168.8.1
```

A device that uses a VPN or its own DNS server does not ask the router, and
cannot find the name.

## Create it and its secrets

Run these from the guestbook repo. The `--context` matters, because the
workstation has its own K3s.

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab create namespace guestbook
```

Choose an invite code. People need it to post.

```bash { .workstation title="workstation" }
read -rsp 'Choose an invite code: ' CODE; echo
printf 'INVITE_CODE=%s\nADMIN_SECRET=%s\n' "$CODE" "$(openssl rand -hex 32)" |
  kubectl --context k3s-homelab -n guestbook create secret generic guestbook-secrets --from-env-file=/dev/stdin
unset CODE
```

Make a random database password:

```bash { .workstation title="workstation" }
openssl rand -hex 32 | tr -d '\n' |
  kubectl --context k3s-homelab -n guestbook create secret generic guestbook-db --from-file=password=/dev/stdin
```

Neither command shows the secrets or saves them to a file.

## Deploy it

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab apply -k deploy/overlays/home
kubectl --context k3s-homelab -n guestbook rollout status deploy/guestbook
kubectl --context k3s-homelab -n guestbook get pods -o wide
```

After this first time, [Argo CD](argocd.md) deploys new versions from git.

## Update it with no dropped requests

In the homelab repo, start sending requests:

```bash { .workstation title="workstation" }
make rollout-check
```

While it runs, restart the app from a second terminal:

```bash { .workstation title="workstation" }
kubectl --context k3s-homelab -n guestbook rollout restart deploy/guestbook
```

The check ends with the number of requests that failed. It should be none.

The database is still one copy on one node. If that node is down, so is the app.
