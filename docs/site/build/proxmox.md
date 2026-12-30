# Proxmox and SSH

This page sets up the physical machine `pve01` so that you can manage it over the
network, with no monitor or keyboard.

## Before you start

| Item | Value used here |
|---|---|
| Proxmox VE | 9.3 |
| Machine | Intel Core i7 (9th generation), 32 GB RAM, 1 TB SSD, wired network |
| Network | `192.168.8.0/24`, gateway and DNS `192.168.8.1` |
| Host name | `pve01.home.arpa` |
| Host address | `192.168.8.10` |

On your router, keep `192.168.8.10`, `.20`, `.30` and `.31` out of the DHCP
range. Do not forward any port to these addresses.

## Install Proxmox VE

1. Write the [Proxmox VE installer](https://www.proxmox.com/en/downloads) to a
   USB stick and start the machine from it. Enable virtualisation (VT-x) in the
   BIOS first.
2. Choose `ext4` for the disk. This gives you the `local-lvm` storage for VMs.
3. Set the host name, address, gateway and DNS from the table above, and the
   timezone to `Asia/Singapore`.
4. After the restart, open `https://192.168.8.10:8006` and log in as `root`.

## Use the free package repository

In the web interface, open **pve01 > Updates > Repositories**. Disable the
enterprise repositories, then select **Add** and choose **No-Subscription**.

Then update the host:

```bash { .proxmox title="pve01" }
apt-get update
apt-get dist-upgrade
reboot
```

## Create an SSH key

```bash { .workstation title="workstation" }
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_homelab
ssh-copy-id -i ~/.ssh/id_ed25519_homelab.pub root@192.168.8.10
```

Give the key a passphrase. The private key stays on the workstation.

## Create an admin user

Replace `admin` with the name you want.

```bash { .proxmox title="pve01" }
apt-get install -y sudo
adduser admin
usermod -aG sudo admin
```

```bash { .workstation title="workstation" }
ssh-copy-id -i ~/.ssh/id_ed25519_homelab.pub admin@192.168.8.10
```

## Add SSH aliases

Add this to `~/.ssh/config`:

```text { .workstation title="workstation" }
Host pve01
  HostName 192.168.8.10
  User admin
  IdentityFile ~/.ssh/id_ed25519_homelab
  IdentitiesOnly yes

Host pve01-root
  HostName 192.168.8.10
  User root
  IdentityFile ~/.ssh/id_ed25519_homelab
  IdentitiesOnly yes
```

Check that `ssh pve01` and `ssh pve01-root` both work before you go on.

## Turn off password login

!!! warning "You can lock yourself out"

    Keep one SSH session open until a second one has logged in with the new
    settings. Without a session or a monitor, you cannot repair a mistake.

```bash { .proxmox title="pve01" }
cat > /etc/ssh/sshd_config.d/00-homelab-hardening.conf <<'CONF'
Port 22
PermitRootLogin prohibit-password
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitEmptyPasswords no
X11Forwarding no
CONF
sshd -t && systemctl reload ssh
```

SSH uses the first value it reads for a setting, so the `00-` at the start of the
file name makes this file win over later ones.

```bash { .workstation title="workstation" }
ssh pve01 true && ssh pve01-root true && echo "key login works"
```
