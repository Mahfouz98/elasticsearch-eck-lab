#!/usr/bin/env bash
set -uo pipefail
fail=0
warn() { printf 'WARN: %s\n' "$*"; }
pass() { printf 'PASS: %s\n' "$*"; }
check_cmd() { command -v "$1" >/dev/null 2>&1 && pass "$1 installed: $(command -v "$1")" || { warn "$1 not found"; fail=1; }; }

[[ "$(uname -m)" == "x86_64" ]] && pass "architecture x86_64" || { warn "unsupported architecture: $(uname -m)"; fail=1; }
check_cmd helm
check_cmd terraform
if command -v kubectl >/dev/null 2>&1; then KUBECTL=kubectl
elif command -v k3s >/dev/null 2>&1; then KUBECTL="k3s kubectl"
else warn "neither kubectl nor k3s found"; KUBECTL=""; fail=1
fi

KUBECONFIG_PATH="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"
if [[ -n "$KUBECTL" ]]; then
  if $KUBECTL --kubeconfig "$KUBECONFIG_PATH" get --raw=/readyz >/dev/null 2>&1; then
    pass "K3s/Kubernetes API ready"
    nodes="$($KUBECTL --kubeconfig "$KUBECONFIG_PATH" get nodes --no-headers 2>/dev/null | wc -l)"
    [[ "$nodes" -eq 1 ]] && pass "exactly one node (expected lab topology)" || warn "found $nodes nodes; lab design expects exactly one"
    $KUBECTL --kubeconfig "$KUBECONFIG_PATH" get storageclass local-path >/dev/null 2>&1 && pass "local-path StorageClass exists" || { warn "local-path StorageClass missing"; fail=1; }
    $KUBECTL --kubeconfig "$KUBECONFIG_PATH" get nodes -o wide
  else warn "Kubernetes API unavailable using $KUBECONFIG_PATH (permissions may require sudo/read access)"; fail=1
  fi
fi

map_count="$(sysctl -n vm.max_map_count 2>/dev/null || echo 0)"
[[ "$map_count" -ge 1048576 ]] && pass "vm.max_map_count=$map_count" || warn "vm.max_map_count=$map_count; expected at least 1048576"
if swapon --noheadings --show 2>/dev/null | grep -q .; then
  warn "SWAP IS ENABLED. Elasticsearch recommends disabling it; for this session run: sudo swapoff -a. The less-preferred lab alternative is vm.swappiness=1. This script changes neither."
  swapon --show
else pass "swap disabled"; fi
cpus="$(nproc)"; [[ "$cpus" -ge 8 ]] && pass "$cpus logical CPUs" || warn "only $cpus logical CPUs"
avail_kib="$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)"
avail_gib=$((avail_kib / 1024 / 1024))
[[ "$avail_kib" -ge $((10*1024*1024)) ]] && pass "approximately ${avail_gib}GiB memory available" || warn "only approximately ${avail_gib}GiB available; three 3Gi pods plus K3s/operator need headroom"
disk_kib="$(df -Pk . | awk 'NR==2 {print $4}')"; disk_gib=$((disk_kib / 1024 / 1024))
[[ "$disk_kib" -ge $((20*1024*1024)) ]] && pass "approximately ${disk_gib}GiB disk available" || warn "only approximately ${disk_gib}GiB disk available"
command -v weed >/dev/null 2>&1 && pass "SeaweedFS weed command installed" || warn "SeaweedFS weed command not found (install/start it before snapshots)"
if [[ -n "${S3_ENDPOINT:-}" ]]; then "$(dirname "$0")/test-seaweedfs-connectivity.sh" "$S3_ENDPOINT" || fail=1; else warn "S3_ENDPOINT unset; skipping SeaweedFS TCP check"; fi
exit "$fail"

