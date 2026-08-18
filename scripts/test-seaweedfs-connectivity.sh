#!/usr/bin/env bash
set -euo pipefail
endpoint="${S3_ENDPOINT:-${1:-}}"
if [[ -z "$endpoint" ]]; then echo "Usage: S3_ENDPOINT=http://NODE_IP:8333 $0" >&2; exit 2; fi
hostport="${endpoint#*://}"; hostport="${hostport%%/*}"
host="${hostport%:*}"; port="${hostport##*:}"
if [[ "$host" == "$port" ]]; then port=8333; fi
timeout 5 bash -c "</dev/tcp/$host/$port" && echo "PASS: TCP $host:$port reachable" || { echo "FAIL: TCP $host:$port unreachable" >&2; exit 1; }

