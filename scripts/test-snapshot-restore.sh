#!/usr/bin/env bash
set -euo pipefail
trap 'echo "FAIL: backup/restore validation stopped at line $LINENO" >&2' ERR
for cmd in curl jq; do command -v "$cmd" >/dev/null || { echo "$cmd is required" >&2; exit 2; }; done
ES_URL="${ES_URL:-https://localhost:9200}"
ES_USER="${ES_USER:-elastic}"
ES_CA_FILE="${ES_CA_FILE:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/secrets/http-ca.crt}"
ES_PASSWORD="${ES_PASSWORD:-${TF_VAR_elasticsearch_password:-}}"
POLICY="${SLM_POLICY:-lab-snapshot-policy}"
INDEX="lab-restore-test"
TIMEOUT="${SNAPSHOT_TIMEOUT_SECONDS:-600}"
[[ -n "$ES_PASSWORD" ]] || { echo "Set TF_VAR_elasticsearch_password or ES_PASSWORD" >&2; exit 2; }
[[ -r "$ES_CA_FILE" ]] || { echo "CA file not readable: $ES_CA_FILE" >&2; exit 2; }
api() { curl --fail-with-body --silent --show-error --cacert "$ES_CA_FILE" -u "$ES_USER:$ES_PASSWORD" "$@"; }

# Safe rerun: remove only this script's dedicated test index if present.
api -X DELETE "$ES_URL/$INDEX" >/dev/null 2>&1 || true
run_id="$(date -u +%Y%m%dT%H%M%SZ)-$$"
api -X PUT "$ES_URL/$INDEX" -H 'Content-Type: application/json' -d '{"settings":{"number_of_shards":1,"number_of_replicas":1}}' >/dev/null
for n in 1 2 3 4 5; do
  api -X PUT "$ES_URL/$INDEX/_doc/$n" -H 'Content-Type: application/json' -d "{\"run_id\":\"$run_id\",\"sequence\":$n}" >/dev/null
done
api -X POST "$ES_URL/$INDEX/_refresh" >/dev/null
count="$(api "$ES_URL/$INDEX/_count?q=run_id:$run_id" | jq -r .count)"
[[ "$count" -eq 5 ]] || { echo "FAIL: expected 5 documents before snapshot, got $count" >&2; exit 1; }
snapshot="$(api -X POST "$ES_URL/_slm/policy/$POLICY/_execute" | jq -er .snapshot_name)"
deadline=$((SECONDS + TIMEOUT))
while (( SECONDS < deadline )); do
  state="$(api "$ES_URL/_snapshot/lab-s3-repository/$snapshot" | jq -r '.snapshots[0].state // "PENDING"')"
  [[ "$state" == "SUCCESS" ]] && break
  [[ "$state" == "FAILED" || "$state" == "PARTIAL" ]] && { echo "FAIL: snapshot state $state" >&2; exit 1; }
  sleep 5
done
[[ "${state:-}" == "SUCCESS" ]] || { echo "FAIL: snapshot timed out after ${TIMEOUT}s" >&2; exit 1; }
api -X DELETE "$ES_URL/$INDEX" >/dev/null
code="$(curl --silent --output /dev/null --write-out '%{http_code}' --cacert "$ES_CA_FILE" -u "$ES_USER:$ES_PASSWORD" "$ES_URL/$INDEX")"
[[ "$code" == "404" ]] || { echo "FAIL: index deletion returned HTTP $code" >&2; exit 1; }
api -X POST "$ES_URL/_snapshot/lab-s3-repository/$snapshot/_restore?wait_for_completion=true" -H 'Content-Type: application/json' -d "{\"indices\":\"$INDEX\",\"include_global_state\":false}" >/dev/null
api "$ES_URL/_cluster/health/$INDEX?wait_for_status=yellow&timeout=120s" | jq -e '.timed_out == false' >/dev/null
count="$(api "$ES_URL/$INDEX/_count?q=run_id:$run_id" | jq -r .count)"
[[ "$count" -eq 5 ]] || { echo "FAIL: expected 5 restored documents, got $count" >&2; exit 1; }
echo "PASS: snapshot $snapshot restored all 5 uniquely identified documents (run $run_id)"

