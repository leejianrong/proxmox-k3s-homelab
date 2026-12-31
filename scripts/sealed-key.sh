#!/usr/bin/env bash
# Keep a copy of the Sealed Secrets private key in Dopbase. The key is never
# printed and never written to disk.
#   scripts/sealed-key.sh backup|check|restore
set -euo pipefail
export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}"
CONTEXT=k3s-homelab
VAULT=homelab/production
NAME=SEALED_SECRETS_KEY
LABEL=sealedsecrets.bitnami.com/sealed-secrets-key

keys() {
  kubectl --context "$CONTEXT" -n kube-system get secret -l "$LABEL" -o json |
    jq 'del(.metadata, .items[].metadata.uid, .items[].metadata.resourceVersion,
            .items[].metadata.creationTimestamp, .items[].metadata.ownerReferences,
            .items[].metadata.managedFields)'
}

case "${1:-}" in
  backup)
    count="$(keys | jq '.items | length')"
    [[ "$count" -gt 0 ]] || { echo "No sealing key in the cluster." >&2; exit 1; }
    keys | dopbase secret set "$VAULT" "$NAME" --stdin
    echo "Saved $count key(s) to $VAULT as $NAME."
    ;;
  check)
    # Seal a test value with the cluster, then open it with the saved copy.
    sealed="$(kubectl create secret generic backup-check -n default \
        --from-literal=word=works --dry-run=client -o json |
      kubeseal --context "$CONTEXT" -o json)"
    # shellcheck disable=SC2016
    opened="$(printf '%s' "$sealed" | dopbase run "$VAULT" --only "$NAME" -- bash -c \
      'kubeseal --recovery-unseal --recovery-private-key <(printf %s "$SEALED_SECRETS_KEY") -o json')"
    [[ "$(jq -r '.data.word | @base64d' <<<"$opened")" == works ]] ||
      { echo "FAIL: the saved key cannot open a new SealedSecret." >&2; exit 1; }
    echo "ok: the saved key opens a new SealedSecret."
    ;;
  restore)
    # For a rebuilt cluster. The controller reads keys when it starts.
    # shellcheck disable=SC2016
    dopbase run "$VAULT" --only "$NAME" -- bash -c \
      'printf %s "$SEALED_SECRETS_KEY" | kubectl --context "$1" apply -f -' _ "$CONTEXT"
    kubectl --context "$CONTEXT" -n kube-system rollout restart \
      deployment/sealed-secrets-controller
    ;;
  *) echo "usage: $0 backup|check|restore" >&2; exit 2 ;;
esac
