# Sealed Secrets

Argo CD builds the cluster from git, so passwords have to be in git too. This repo
is public, so they cannot go in as plain text.

Sealed Secrets is a small program that runs as one pod in the cluster, in the
`kube-system` namespace. It is not an outside service and needs no account. It
works with two keys:

| Key | Where it is | What it does |
|---|---|---|
| Public | Anyone can have it | Encrypts a value |
| Private | In the cluster, with a copy in Dopbase | Decrypts it |

```mermaid
flowchart TD
  a[Password on your PC] -->|kubeseal, with the public key| b[SealedSecret]
  b -->|push| c[Public repo on GitHub]
  c -->|Argo CD applies it| d[Sealed Secrets controller]
  d -->|decrypts with the private key| e[Normal Secret]
  e --> f[App reads it]
```

## Why the private key is backed up

A rebuilt cluster makes a new key, and the new key cannot read what is already in
git. With the old key restored, everything in git works again.

Anyone who has the private key can read every secret in the repo, including old
ones in the git history. If it leaks, replace the key and every secret.

## Rotation and quantum computers

Secret values and the key are changed every three months. Changing the values is
the part that protects, because old encrypted copies stay in the git history.

The encryption uses RSA-OAEP with AES-256-GCM. A large enough quantum computer
could break RSA. None exists today, and Sealed Secrets has no released
post-quantum option.
