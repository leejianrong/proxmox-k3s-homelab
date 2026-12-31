# Keep the settings known to be safe. Hide every other value, and drop comments.
BEGIN {
  n = split("write-kubeconfig-mode tls-san node-ip node-name server secrets-encryption disable " \
            "node-label node-taint cluster-cidr service-cidr flannel-backend flannel-iface " \
            "cluster-init advertise-address bind-address cluster-domain token-file agent-token-file", k, " ")
  for (i = 1; i <= n; i++) safe[k[i]] = 1
}
/^[[:space:]]*(#|$)/ { next }
/^---/ { next }
/^[A-Za-z0-9_-]+\+?:/ {
  key = $0; sub(/\+?:.*/, "", key)
  show = (key in safe)
  if (show) print; else print key ": REDACTED"
  next
}
show && /^[[:space:]-]/ { print }
