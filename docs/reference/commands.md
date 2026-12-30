# Useful commands

Run these on the K3s server node.

| Command | Purpose |
|---|---|
| `sudo k3s kubectl get nodes` | Check node readiness |
| `sudo k3s kubectl get pods -A` | Check all pods |
| `sudo k3s kubectl get pods -A -o wide` | See pod IPs and assigned nodes |
| `sudo k3s kubectl describe node <node>` | Inspect detailed node conditions |
| `sudo k3s kubectl describe pod <pod> -n <namespace>` | Investigate pod problems |
| `sudo k3s kubectl logs <pod> -n <namespace>` | Retrieve container logs |
| `sudo k3s kubectl get events -A --sort-by=.lastTimestamp` | Inspect cluster events |
| `sudo journalctl -u k3s` | Inspect server service logs |
| `sudo journalctl -u k3s-agent` | Inspect worker service logs |
| `sudo k3s kubectl top nodes` | View node resource utilization |
