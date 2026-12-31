# Sealed Secrets

Puts passwords in this public repo in encrypted form. For how it works, see
[Concepts](../concepts/sealed-secrets.md).

## Install kubeseal on your PC

Download `kubeseal` 0.41.2 and its checksum file from the
[release page](https://github.com/bitnami/sealed-secrets/releases/tag/v0.41.2),
then:

```bash
grep ' kubeseal-0.41.2-linux-amd64.tar.gz$' sealed-secrets_0.41.2_checksums.txt | sha256sum -c -
tar -xzf kubeseal-0.41.2-linux-amd64.tar.gz kubeseal
install -m 0755 kubeseal ~/.local/bin/kubeseal
```

## Install the controller

Argo CD installs it from `cluster/apps/sealed-secrets.yaml`. Push, then check:

```bash
kubectl --context k3s-homelab -n kube-system get pods -l app.kubernetes.io/name=sealed-secrets
```

## Back up the private key

You need Dopbase with a `homelab/production` environment, and you must be logged in.

```bash
make sealed-key-backup
make sealed-key-check
```

The second command must print `ok`. Keep an encrypted `dopbase backup` off this PC
too, with Dopbase's master key stored apart from it.

## Seal a secret

Run this from the repo that owns the app. It reads the value without showing it.

```bash
read -rsp 'Value: ' value && echo
printf '%s' "$value" |
  kubectl create secret generic my-secret -n my-app \
    --from-file=password=/dev/stdin --dry-run=client -o json |
  kubeseal --context k3s-homelab -o yaml > my-secret-sealed.yaml
unset value
```

Commit `my-secret-sealed.yaml`. The secret only opens with this name in this
namespace.

## After a rebuild

Once the controller is running:

```bash
make sealed-key-restore
```

## What not to seal

Seal only values that work inside the cluster, such as database passwords. A token
that works from the internet (Cloudflare Tunnel, R2, a bot or a paid service) stays
in Dopbase and is created in the cluster by a script, so it is never in git.
