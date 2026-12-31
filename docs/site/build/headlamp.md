# Helm and Headlamp

Helm installs packaged applications on the cluster. Headlamp is a web dashboard
for it. You reach Headlamp through a tunnel from the workstation, so it is not
on the network.

## Install Helm

```bash { .workstation title="workstation" }
f=helm-v4.3.3-linux-amd64.tar.gz
curl -fLO https://get.helm.sh/$f
curl -fLO https://get.helm.sh/$f.sha256sum
sha256sum -c $f.sha256sum
tar -xzf $f
install -m 755 linux-amd64/helm ~/.local/bin/helm
helm version --short
```

## Install Headlamp

[Argo CD](argocd.md) installs it from `cluster/apps/headlamp.yaml`, so there is
nothing to run. To change it, edit the files in `cluster/headlamp/` and push.

`values.yaml` gives Headlamp no permissions of its own. `viewer-rbac.yaml` makes a
read-only login that cannot see Secrets.

## Open it

```bash { .workstation title="workstation" }
make headlamp
```

In a second terminal, make a login token:

```bash { .workstation title="workstation" }
make headlamp-token
```

Open the address that the first command printed and paste the token. Press
`Ctrl+C` in the first terminal to close the tunnel.

A token lasts eight hours. After that, make a new one. For a longer one, run
`make headlamp-token FOR=24h`. A longer token is a bigger risk if it leaks.

With `wl-clipboard` installed (`sudo apt install wl-clipboard`), the token goes
to the clipboard and does not show on screen.

!!! warning "Keep the token private"

    Do not paste it into a chat or a file in git.
