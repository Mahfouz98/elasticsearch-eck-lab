#!/usr/bin/env bash
set -euo pipefail
KUBECONFIG_PATH="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
NAMESPACE="${ES_NAMESPACE:-elasticsearch}"
CLUSTER="${ES_CLUSTER:-lab-es}"
KUBECTL="${KUBECTL:-kubectl}"
password="$($KUBECTL --kubeconfig "$KUBECONFIG_PATH" -n "$NAMESPACE" get secret "${CLUSTER}-es-elastic-user" -o go-template='{{.data.elastic | base64decode}}')"
printf 'Run this without shell tracing in your current shell:\n'
printf 'export TF_VAR_elasticsearch_password=%q\n' "$password"
unset password

