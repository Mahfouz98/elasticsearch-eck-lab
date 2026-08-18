#!/usr/bin/env bash
set -euo pipefail
KUBECONFIG_PATH="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
NAMESPACE="${ES_NAMESPACE:-elasticsearch}"
CLUSTER="${ES_CLUSTER:-lab-es}"
LOCAL_PORT="${ES_LOCAL_PORT:-9200}"
KUBECTL="${KUBECTL:-kubectl}"
printf 'Forwarding https://localhost:%s to service/%s-es-http. Press Ctrl-C to stop.\n' "$LOCAL_PORT" "$CLUSTER"
exec $KUBECTL --kubeconfig "$KUBECONFIG_PATH" -n "$NAMESPACE" port-forward "service/${CLUSTER}-es-http" "${LOCAL_PORT}:9200"

