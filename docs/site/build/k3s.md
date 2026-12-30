# Install K3s

This page installs one K3s server and joins two workers.

| Setting | Value |
|---|---|
| Datastore | SQLite |
| Pod network | Flannel VXLAN, `10.42.0.0/16` |
| Service network | `10.43.0.0/16` |
| API address | `https://192.168.8.20:6443` |
| Secrets in the datastore | Encrypted |

## Choose the version

All nodes must run the same version. The repo pins it in `config/k3s/version`.
To move to the current stable release, write it to that file:

```bash { .workstation title="workstation" }
curl -fsSL https://update.k3s.io/v1-release/channels |
  python3 -c 'import json,sys; print(next(x["latest"] for x in json.load(sys.stdin)["data"] if x["id"] == "stable"))' \
  > config/k3s/version
```

Copy the version to every node. Run this from the repo root.

```bash { .workstation title="workstation" }
for node in k3s-server-01 k3s-worker-01 k3s-worker-02; do
  scp config/k3s/version "$node":k3s-version.txt
done
```

## Check the firewall

```bash { .server title="each node" }
sudo ufw status
```

The expected output is `Status: inactive`. If UFW is active, allow the
[ports K3s needs](https://docs.k3s.io/installation/requirements) first. Never
expose UDP 8472 (the pod network) outside your own network.

## Configure the server

The workers get their own join token, which cannot add more servers.

```bash { .server title="k3s-server-01" }
sudo install -d -m 700 /etc/rancher/k3s
sudo sh -c 'umask 077; openssl rand -hex 32 > /etc/rancher/k3s/agent-token'

sudo tee /etc/rancher/k3s/config.yaml >/dev/null <<'CONF'
node-name: k3s-server-01
node-ip: 192.168.8.20
advertise-address: 192.168.8.20
tls-san:
  - 192.168.8.20
cluster-cidr: 10.42.0.0/16
service-cidr: 10.43.0.0/16
cluster-domain: cluster.local
flannel-backend: vxlan
write-kubeconfig-mode: "0600"
secrets-encryption: true
agent-token-file: /etc/rancher/k3s/agent-token
CONF
sudo chmod 600 /etc/rancher/k3s/config.yaml
```

## Install the server

```bash { .server title="k3s-server-01" }
curl -fsSL https://get.k3s.io -o install-k3s.sh
less install-k3s.sh   # read it before you run it, then press q
sudo env INSTALL_K3S_VERSION="$(cat k3s-version.txt)" sh install-k3s.sh server
```

Check it:

```bash { .server title="k3s-server-01" }
sudo systemctl is-active k3s
sudo k3s kubectl wait --for=condition=Ready node/k3s-server-01 --timeout=300s
sudo k3s secrets-encrypt status
```

Expect `active`, `condition met` and `Encryption Status: Enabled`.

## Give the workers the join token

This copies the token from the server to each worker without showing it.

```bash { .workstation title="workstation" }
set -o pipefail
for node in k3s-worker-01 k3s-worker-02; do
  ssh "$node" 'sudo install -d -m 700 /etc/rancher/k3s'
  ssh k3s-server-01 'sudo cat /var/lib/rancher/k3s/server/agent-token' |
    ssh "$node" 'sudo sh -c "umask 077; cat > /etc/rancher/k3s/join-token"'
done
```

!!! warning "Keep the token private"

    Do not print it, paste it into a chat or put it in git.

## Join the workers

On `k3s-worker-01`:

```bash { .worker title="k3s-worker-01" }
sudo tee /etc/rancher/k3s/config.yaml >/dev/null <<'CONF'
server: https://192.168.8.20:6443
token-file: /etc/rancher/k3s/join-token
node-name: k3s-worker-01
node-ip: 192.168.8.30
CONF
sudo chmod 600 /etc/rancher/k3s/config.yaml
```

On `k3s-worker-02`:

```bash { .worker title="k3s-worker-02" }
sudo tee /etc/rancher/k3s/config.yaml >/dev/null <<'CONF'
server: https://192.168.8.20:6443
token-file: /etc/rancher/k3s/join-token
node-name: k3s-worker-02
node-ip: 192.168.8.31
CONF
sudo chmod 600 /etc/rancher/k3s/config.yaml
```

Then install the agent on each worker:

```bash { .worker title="each worker" }
curl -fsSL https://get.k3s.io -o install-k3s.sh
sudo env INSTALL_K3S_VERSION="$(cat k3s-version.txt)" sh install-k3s.sh agent
sudo systemctl is-active k3s-agent
```

Label the workers so that their role shows in the node list:

```bash { .server title="k3s-server-01" }
for node in k3s-worker-01 k3s-worker-02; do
  sudo k3s kubectl label node "$node" node-role.kubernetes.io/worker=worker
done
```

## Check the cluster

```bash { .server title="k3s-server-01" }
sudo k3s kubectl get nodes -o wide
sudo k3s kubectl get pods -A
sudo k3s kubectl get storageclass
sudo k3s kubectl top nodes
```

Three nodes are `Ready` on the same version. System pods are `Running` or
`Completed`, and `local-path` is the default storage class.

The pod ranges of the nodes may not be in sequence (for example `10.42.0.0/24`,
`10.42.1.0/24`, `10.42.3.0/24`). This is normal.

## Test traffic between workers

```bash { .server title="k3s-server-01" }
sudo k3s kubectl create namespace homelab-test
for n in 01 02; do
  sudo k3s kubectl run net-test-$n -n homelab-test --image=busybox:1.37 \
    --overrides="{\"spec\":{\"nodeName\":\"k3s-worker-$n\"}}" -- sleep 3600
done
sudo k3s kubectl wait --for=condition=Ready pod --all -n homelab-test --timeout=180s

ip2=$(sudo k3s kubectl get pod net-test-02 -n homelab-test -o jsonpath='{.status.podIP}')
sudo k3s kubectl exec -n homelab-test net-test-01 -- ping -c 3 "$ip2"
sudo k3s kubectl exec -n homelab-test net-test-01 -- nslookup kubernetes.default.svc.cluster.local

sudo k3s kubectl delete namespace homelab-test
```

The ping loses no packets, and the name resolves to `10.43.0.1`.

## If something fails

```bash { .server title="k3s-server-01" }
sudo journalctl -u k3s -n 80 --no-pager
```

```bash { .worker title="the failing worker" }
sudo journalctl -u k3s-agent -n 80 --no-pager
```

Common causes are a wrong server address, a wrong token, a blocked port 6443, two
nodes with one name, or a wrong clock.
