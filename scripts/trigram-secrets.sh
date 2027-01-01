#!/usr/bin/env bash
# Copy Trigram's secrets from Dopbase into the cluster. Values are never
# printed, written to disk or put in git. Run it again after changing one.
set -euo pipefail
export KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}"
export CONTEXT=k3s-homelab
export NS=trigram
VAULT=homelab/production
KEYS=R2_ENDPOINT,TRIGRAM_S3_ACCESS_KEY_ID,TRIGRAM_S3_SECRET_ACCESS_KEY,TRIGRAM_TURNSTILE_SECRET,TRIGRAM_OPERATOR_KEY

kubectl --context "$CONTEXT" get namespace "$NS" >/dev/null ||
  { echo "Namespace $NS is missing. Merge it and let Argo CD sync first." >&2; exit 1; }

# shellcheck disable=SC2016
dopbase run "$VAULT" --only "$KEYS" -- bash -c '
  set -euo pipefail
  [[ "$R2_ENDPOINT" =~ ^https://[a-z0-9]+\.r2\.cloudflarestorage\.com$ ]] ||
    { echo "R2_ENDPOINT should look like https://<account-id>.r2.cloudflarestorage.com with nothing after it." >&2; exit 1; }
  jq -n "
    def secret(name; data): {apiVersion: \"v1\", kind: \"Secret\", metadata: {name: name}, stringData: data};
    {apiVersion: \"v1\", kind: \"List\", items: [
      secret(\"trigram-s3\"; {S3_ENDPOINT: env.R2_ENDPOINT,
        S3_ACCESS_KEY_ID: env.TRIGRAM_S3_ACCESS_KEY_ID,
        S3_SECRET_ACCESS_KEY: env.TRIGRAM_S3_SECRET_ACCESS_KEY}),
      secret(\"trigram-turnstile\"; {TURNSTILE_SECRET: env.TRIGRAM_TURNSTILE_SECRET}),
      secret(\"trigram-operator\"; {OPERATOR_KEY: env.TRIGRAM_OPERATOR_KEY})
    ]}" |
    kubectl --context "$CONTEXT" -n "$NS" apply --server-side -f -
'

# Running pods keep the old values until they restart.
for name in trigram-trigram trigram-trigram-optimizer; do
  if kubectl --context "$CONTEXT" -n "$NS" get deploy "$name" >/dev/null 2>&1; then
    kubectl --context "$CONTEXT" -n "$NS" rollout restart "deploy/$name"
  fi
done
