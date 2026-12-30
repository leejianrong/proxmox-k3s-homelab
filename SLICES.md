# Proxmox K3s homelab: slices

Each slice ends in something you can see, and adds its reference pages. App teams
move their own apps once V9 is done.

## V1: Docs site live

**Delivers:** R1, R7

**Build plan**

1. Propose the look and feel as a mock-up and get approval
2. Scaffold Zensical with `uv`, CI checks and Pages deploy
3. Write reference pages for the build so far from the transcripts, scrubbed
4. Add a pre-push gitleaks check

**Demo:** Open the site and follow the pages for the cluster built so far.

### Test plan

#### End-to-end

- A push to `main` updates the public site
- The pages cover Proxmox, SSH, VMs and K3s install, each marked verified or not

#### Integration

- CI fails on a broken link or a detected secret

#### Unit

- shellcheck passes on every script

## V2: Manage the cluster from the workstation

**Delivers:** R1, R6

**Build plan**

1. Copy the kubeconfig, rename its entries, merge as `k3s-homelab`
2. Install Helm and Headlamp
3. Capture node config files into `config/k3s/`
4. Write node health and cluster verification scripts
5. Prove outbound Cloudflare Tunnel works on this network

**Demo:** `kubectl --context k3s-homelab get nodes` shows three Ready nodes.

### Test plan

#### End-to-end

- Both contexts work and the default is not the homelab
- The health script exits non-zero when a node is not Ready
- A throwaway page is reachable through a test tunnel, then removed

#### Integration

- The verify script checks DNS and pod traffic between workers

#### Unit

- shellcheck passes on every script

## V3: First app on the LAN

**Delivers:** R0 (part)

**Build plan**

1. Deploy a small app with Deployment, Service and Ingress
2. Set up local DNS names
3. Scale it and roll an update
4. Document each step

**Demo:** Open the app by name from another device at home.

### Test plan

#### End-to-end

- The app answers by hostname through Traefik
- Deleting a pod leaves the app serving

#### Integration

- A rolling update drops no requests

#### Unit

- Manifests pass schema checks in CI

## V4: GitOps and secrets

**Delivers:** R2, R7

**Build plan**

1. Install Argo CD, private
2. Move the first app and Headlamp under it
3. Install Sealed Secrets and back up its key

**Demo:** Change a value in git and watch the cluster follow.

**Rests on assumption:** Sealed Secrets

### Test plan

#### End-to-end

- A merged change reaches the cluster with no manual command
- A manual change to a managed object is reverted

#### Integration

- A SealedSecret becomes a working Secret

#### Unit

- CI rejects a plain Secret manifest

## V5: Data services

**Delivers:** R0, R4 (part)

**Build plan**

1. Install CloudNativePG and create a sample database
2. Back it up to R2 and restore it
3. Set resource limits and quotas
4. Install Garage when trigram needs it

**Demo:** An app writes a row, its pod restarts, the row is still there.

**Rests on assumption:** CloudNativePG and Garage

### Test plan

#### End-to-end

- Data survives a pod and a node reboot
- A database restores from R2 into a new cluster

#### Integration

- Backup objects in R2 are encrypted

#### Unit

- Resource limits are set on every data service

## V6: Observability

**Delivers:** R3

**Build plan**

1. Install kube-prometheus-stack with short retention
2. Install Loki and Alloy
3. Send alerts to Telegram or Slack
4. Add the external heartbeat
5. Record memory use

**Demo:** Stop a test app and receive the alert on the phone.

**Rests on assumption:** 16 GB of worker RAM is enough

### Test plan

#### End-to-end

- A crashing app raises an alert within 5 minutes
- Powering off the server VM raises an outside alert within 15 minutes
- Logs of a restarted pod are searchable in Grafana

#### Integration

- Every node and app is scraped

#### Unit

- Alert rules pass `promtool check`

## V7: Security and recovery

**Delivers:** R4, R6, R7

**Build plan**

1. Check Proxmox firewall, admin user, two-factor and router settings
2. Apply RBAC, pod security and network policies
3. Back up the K3s datastore, token and sealing key to R2
4. Run and document a restore drill

**Demo:** Destroy a test namespace and restore it from backup.

**Rests on assumption:** R2 use stays under 10 GB

### Test plan

#### End-to-end

- A restore drill brings back app data and records how long it took
- A port scan from the shared network finds no admin port
- R2 use has an alert at 8 GB

#### Integration

- Network policies block traffic between app namespaces

#### Unit

- Workloads pass the restricted pod security checks or list why not

## V8: Public access

**Delivers:** R0, R6

**Build plan**

1. Run `cloudflared` in the cluster for chosen hostnames
2. Add rate limits and an outside uptime check
3. Set up Tailscale access to private services
4. Check Cloudflare upload limits and terms for trigram

**Demo:** Open a test app on a subdomain from mobile data.

**Rests on assumption:** Public hostnames under abangai.dev

### Test plan

#### End-to-end

- The public hostname serves over HTTPS from outside the home
- Argo CD, Grafana, Headlamp, Proxmox and private apps do not answer publicly
- semula and youtube-music answer over Tailscale

#### Integration

- Restarting the tunnel pod causes no lasting outage

#### Unit

- Only listed hostnames are in the tunnel config

## V9: App team onboarding

**Delivers:** R2, R5

**Build plan**

1. Write the deploy guide: images, secrets, database, hostname, dashboards
2. Provide a pipeline and manifest template
3. Add the Argo CD entry pattern per app

**Demo:** A sample app repo goes from push to live with no platform change after its first entry.

### Test plan

#### End-to-end

- A push to the sample app repo reaches the cluster
- A new app is added by following only the guide

#### Integration

- The image is built in GitHub Actions and pulled from GHCR

#### Unit

- The template manifests pass schema checks
