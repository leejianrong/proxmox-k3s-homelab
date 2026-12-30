# Ubuntu template and VMs

This page builds one Ubuntu 24.04 template and makes three VMs from it.

| VM ID | Name | Address | vCPU | RAM | Disk |
|---|---|---|---|---|---|
| 101 | `k3s-server-01` | `192.168.8.20` | 2 | 4 GB | 64 GB |
| 102 | `k3s-worker-01` | `192.168.8.30` | 4 | 8 GB | 128 GB |
| 103 | `k3s-worker-02` | `192.168.8.31` | 4 | 8 GB | 128 GB |

## Copy your public key to Proxmox

```bash { .workstation title="workstation" }
scp ~/.ssh/id_ed25519_homelab.pub pve01-root:/root/homelab.pub
```

## Download the Ubuntu cloud image

```bash { .proxmox title="pve01" }
cd /var/lib/vz/template/iso
wget https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img
wget https://cloud-images.ubuntu.com/noble/current/SHA256SUMS
grep 'noble-server-cloudimg-amd64\.img$' SHA256SUMS | sha256sum -c -
```

The last command must print `OK`.

## Create the template

```bash { .proxmox title="pve01" }
qm create 9000 --name ubuntu-2404-template --ostype l26 \
  --memory 4096 --cores 2 --cpu host --net0 virtio,bridge=vmbr0
qm set 9000 --scsihw virtio-scsi-single \
  --scsi0 local-lvm:0,import-from=/var/lib/vz/template/iso/noble-server-cloudimg-amd64.img
qm set 9000 --ide2 local-lvm:cloudinit --boot order=scsi0
qm set 9000 --serial0 socket --vga serial0 --agent enabled=1
qm set 9000 --ciuser ubuntu --sshkeys /root/homelab.pub --ciupgrade 0
qm set 9000 --nameserver 192.168.8.1 --searchdomain home.arpa
qm template 9000
```

`--ciupgrade 0` stops package upgrades on first boot. A broken package mirror
then cannot make the first boot fail. You upgrade by hand later.

## Clone and configure the VMs

```bash { .proxmox title="pve01" }
qm clone 9000 101 --name k3s-server-01 --full 1 --storage local-lvm
qm clone 9000 102 --name k3s-worker-01 --full 1 --storage local-lvm
qm clone 9000 103 --name k3s-worker-02 --full 1 --storage local-lvm

qm set 101 --cores 2 --memory 4096 --balloon 0 --onboot 1 \
  --startup order=1,up=30 --ipconfig0 ip=192.168.8.20/24,gw=192.168.8.1
qm set 102 --cores 4 --memory 8192 --balloon 0 --onboot 1 \
  --startup order=2 --ipconfig0 ip=192.168.8.30/24,gw=192.168.8.1
qm set 103 --cores 4 --memory 8192 --balloon 0 --onboot 1 \
  --startup order=3 --ipconfig0 ip=192.168.8.31/24,gw=192.168.8.1

qm resize 101 scsi0 64G
qm resize 102 scsi0 128G
qm resize 103 scsi0 128G

qm start 101 && qm start 102 && qm start 103
```

`--balloon 0` gives each node a fixed amount of RAM, which Kubernetes expects.

## Add SSH aliases

```text { .workstation title="workstation" }
Host k3s-server-01
  HostName 192.168.8.20
  User ubuntu
  IdentityFile ~/.ssh/id_ed25519_homelab
  IdentitiesOnly yes

Host k3s-worker-01
  HostName 192.168.8.30
  User ubuntu
  IdentityFile ~/.ssh/id_ed25519_homelab
  IdentitiesOnly yes

Host k3s-worker-02
  HostName 192.168.8.31
  User ubuntu
  IdentityFile ~/.ssh/id_ed25519_homelab
  IdentitiesOnly yes
```

## Prepare each VM

Run this on all three VMs.

```bash { .server title="each node" }
cloud-init status --wait
sudo apt-get update
sudo apt-get dist-upgrade
sudo apt-get install -y qemu-guest-agent curl git vim htop ca-certificates
sudo systemctl start qemu-guest-agent
sudo timedatectl set-timezone Asia/Singapore
sudo reboot
```

## Check the VMs

```bash { .workstation title="workstation" }
for node in k3s-server-01 k3s-worker-01 k3s-worker-02; do
  ssh "$node" 'hostname; nproc; free -h; df -h /; swapon --show; stat -fc %T /sys/fs/cgroup'
done
```

Each node shows the CPU, RAM and disk from the table, no swap, and `cgroup2fs`.

```bash { .proxmox title="pve01" }
for id in 101 102 103; do qm agent $id ping && echo "$id: guest agent OK"; done
```
