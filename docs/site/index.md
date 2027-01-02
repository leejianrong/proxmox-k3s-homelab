# A K3s cluster on one PC

Follow these pages in order to build it again from nothing.

<div class="machines">
<div class="machine workstation"><strong>workstation</strong>kubectl, ssh<br>manages the rest</div>
<div class="machine proxmox"><strong>pve01</strong>192.168.8.10<br>Proxmox, 32 GB, 1 TB</div>
</div>

VMs on `pve01`:

<div class="machines">
<div class="machine server"><strong>k3s-server-01</strong>192.168.8.20<br>2 vCPU, 4 GB</div>
<div class="machine worker"><strong>k3s-worker-01</strong>192.168.8.30<br>4 vCPU, 8 GB</div>
<div class="machine worker"><strong>k3s-worker-02</strong>192.168.8.31<br>4 vCPU, 8 GB</div>
</div>

Start with the [build order](build/index.md).

## For coding agents

The site is also published as Markdown. Give an agent one of these links.

| File | Contains |
|---|---|
| [llms.txt](https://leejianrong.github.io/proxmox-k3s-homelab/llms.txt) | A list of every page with a link to its Markdown copy |
| [llms-full.txt](https://leejianrong.github.io/proxmox-k3s-homelab/llms-full.txt) | All pages in one file |

The label above each command block, such as `workstation` or `k3s-server-01`,
says where to run it.
