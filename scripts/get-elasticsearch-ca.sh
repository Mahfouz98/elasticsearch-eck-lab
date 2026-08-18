#!/usr/bin/env bash
set -euo pipefail
KUBECONFIG_PATH="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
NAMESPACE="${ES_NAMESPACE:-elasticsearch}"
CLUSTER="${ES_CLUSTER:-lab-es}"
KUBECTL="${KUBECTL:-kubectl}"
OUT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/secrets/http-ca.crt}"
umask 077
mkdir -p "$(dirname "$OUT")"
$KUBECTL --kubeconfig "$KUBECONFIG_PATH" -n "$NAMESPACE" get secret "${CLUSTER}-es-http-certs-public" -o go-template='{{index .data "ca.crt" | base64decode}}' > "$OUT"
chmod 600 "$OUT"
printf 'CA certificate written to %s\n' "$OUT"

