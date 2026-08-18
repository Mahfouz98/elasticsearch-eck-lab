# Elasticsearch ECK lab on single-node K3s

This repository deploys ECK and a security-on, three-process Elasticsearch lab in three explicit Terraform stages. It never disables HTTP or transport TLS, never uses a public service or ingress, and does not lower kernel/security settings. Three combined master/data/ingest nodes are the useful compromise for a 15 GiB laptop: they exercise quorum, replicas, rolling changes, snapshots, and restore without six Elasticsearch JVMs.

## Architecture and limitations

```text
                     Ubuntu Server host
  Terraform ──https://localhost:9200 (port-forward + ECK CA)
                         │
  K3s single worker ─────┼── ECK operator [elastic-system]
                         └── lab-es [elasticsearch, ClusterIP]
                             ├── mixed-0 ─ local-path PVC
                             ├── mixed-1 ─ local-path PVC
                             └── mixed-2 ─ local-path PVC
                                  │ path-style S3
  SeaweedFS on host :8333 ◀───────┘
```

All three pods can share the only host because lab values use **preferred**, not required, pod anti-affinity. There is no physical HA: a worker, disk, kernel, or host outage affects every member. Production requires hard hostname anti-affinity and separate failure domains. More detail is in [architecture/README.md](architecture/README.md).

## Prerequisites and host checks

Required locally: K3s access, Helm 3, Terraform >= 1.5, `kubectl` (or set `KUBECTL` for helper scripts), `curl`, and `jq`. The default kubeconfig is `/etc/rancher/k3s/k3s.yaml`; grant your user read permission or run commands in an appropriately privileged shell. Run:

```bash
cd elasticsearch-eck-lab
make preflight
```

The script is read-only. It checks architecture, Kubernetes readiness/node count, `local-path`, CPUs, memory, disk, `vm.max_map_count`, swap, tools, SeaweedFS, and optional S3 TCP reachability. Set `S3_ENDPOINT=http://NODE_INTERNAL_IP:8333` to enable that connectivity test.

Elasticsearch recommends no swap. This host currently has swap, so disable it for the current boot before the lab:

```bash
sudo swapoff -a
```

The scripts do not edit `/etc/fstab`. If swap cannot be disabled in this disposable lab, `vm.swappiness=1` is a less-preferred mitigation. The host's `vm.max_map_count=1048576` is sufficient; no privileged init container and no `node.store.allow_mmap: false` workaround are used.

## SeaweedFS on the host

Install SeaweedFS using its official release/package procedure, then start an S3-capable SeaweedFS deployment bound to an address reachable from pods. The exact command depends on whether you run the compact `weed server -s3` lab mode or separate master/volume/filer/S3 services. Do not use `localhost` as the Elasticsearch endpoint: determine the K3s node InternalIP with `kubectl get nodes -o wide` and use `http://<InternalIP>:8333`.

Create the bucket before stage 3, using an S3 client configured with the same lab credentials, for example:

```bash
aws --endpoint-url http://<K3S_NODE_IP>:8333 s3 mb s3://elasticsearch-lab-backups
S3_ENDPOINT=http://<K3S_NODE_IP>:8333 ./scripts/test-seaweedfs-connectivity.sh
```

Keep the SeaweedFS data outside this Git repository. Confirm its credentials/auth mode and that host firewall rules allow pod-to-node TCP 8333. HTTP is acceptable only for this host-local lab; production should use approved TLS settings for FlashBlade.

## Deployment order

Copy examples to ignored `terraform.tfvars` files and replace placeholders:

```bash
cp terraform/00-eck-operator/terraform.tfvars.example terraform/00-eck-operator/terraform.tfvars
cp terraform/10-elasticsearch/terraform.tfvars.example terraform/10-elasticsearch/terraform.tfvars
cp terraform/20-elasticsearch-config/terraform.tfvars.example terraform/20-elasticsearch-config/terraform.tfvars
make operator-init && make operator-plan
make operator-apply
make elasticsearch-init && make elasticsearch-plan
make elasticsearch-apply
make status
```

Stage 1 creates `elastic-system`, CRDs, and one operator restricted to the `elasticsearch` namespace. Stage 2 creates that namespace, `snapshot-settings`, and the official `eck-elasticsearch` release. It requests/limits each pod at 500m/2 CPU and 3Gi/3Gi memory, lets Elasticsearch size heap automatically, provisions one configurable `local-path` RWO PVC per pod, preserves PVCs on cluster deletion, uses ECK's default PDB, and permits only one unavailable node during controlled changes.

The S3 access and secret keys are sensitive Terraform inputs and become ECK keystore entries. They are absent from repository configuration, but **Kubernetes Secrets managed by Terraform put their plaintext values in Terraform state**. That is acceptable only for this disposable lab; protect/delete state accordingly. Production should use Vault plus External Secrets (or another approved secret-management integration) and an encrypted, access-controlled state backend.

## Bootstrap stage 3 securely

In terminal 1:

```bash
./scripts/get-elasticsearch-ca.sh
make es-port-forward
```

The self-signed HTTP certificate includes `localhost` and `127.0.0.1`; transport TLS remains ECK-managed. In terminal 2, export the generated password without committing it:

```bash
eval "$(./scripts/get-elasticsearch-credentials.sh | tail -1)"
make config-init && make config-plan
make config-apply
```

The helper necessarily emits a shell export line, so use it only in a private terminal with history/process controls appropriate to a lab; it does not log or echo the password during tests. Alternatively obtain the secret yourself and set `TF_VAR_elasticsearch_password`. Terraform cannot declaratively own a reliable long-running interactive `kubectl port-forward`: it is an ephemeral local process whose lifecycle is unrelated to desired cluster state. It is therefore an explicit stage-3 prerequisite. The provider verifies TLS with `secrets/http-ca.crt`; `insecure=true` is never used.

Stage 3 registers verified `lab-s3-repository`, creates a 15-minute SLM policy (1 day, min 4, max 96, global state included), and creates a `lab-*` template with one primary and one replica.

## Backup/restore validation

With the forward running and password exported:

```bash
make test-backup
```

The bounded script creates only `lab-restore-test`, writes five run-tagged documents, executes SLM, waits for success, deletes the index, restores it, waits for recovery, and checks all five documents. It is safe to rerun and uses `--cacert`, never `curl -k`.

## Repository analysis

Start small in the lab (this API can consume meaningful storage and bandwidth):

```bash
curl --fail-with-body --cacert secrets/http-ca.crt \
  -u "elastic:$TF_VAR_elasticsearch_password" \
  -X POST 'https://localhost:9200/_snapshot/lab-s3-repository/_analyze?blob_count=10&max_blob_size=1mb&timeout=2m'
```

Passing this is evidence of basic repository semantics, not production qualification. Before FlashBlade go-live, rerun against the production endpoint with progressively larger `blob_count`, `max_blob_size`, concurrency/write-node parameters supported by that Elasticsearch version, and a timeout sized for the workload. Monitor FlashBlade and cluster resource use; select scale based on expected snapshot concurrency/object sizes rather than blindly running an extreme test.

## Troubleshooting

- Pods Pending: inspect `kubectl -n elasticsearch describe pod`; check 9Gi requested memory plus system headroom, PVC binding, and node taints.
- Repository verification fails: confirm the bucket exists, endpoint is reachable **from pods**, credentials match, and the endpoint given to stage 2 is consistent with stage 3. Secure-setting changes cause ECK-managed rolling restarts.
- TLS hostname error: reapply stage 2 if the certificate predates SAN values, refresh the CA file, and forward to `localhost`, not an arbitrary hostname.
- Stage 3 connection refused: keep the foreground port-forward terminal alive.
- Yellow health: one replica is expected to allocate on a second process; inspect `_cat/shards` if it remains unassigned.
- Chart/version incompatibility: verify the chosen Elasticsearch version is supported by the chosen ECK operator before upgrading, and plan each stage independently.

## Production mapping and access

The [production reference values](helm/eck-elasticsearch-values-prod-reference.yaml) show three dedicated masters, three-or-more data/ingest nodes, hard hostname anti-affinity, placeholders for measured compute/storage, ClusterIP and TLS, and FlashBlade endpoint configuration. It is not deployed by Terraform. Validate FlashBlade with repository analysis and full restore exercises before go-live. CPU, RAM, disk, shards, retention, and node count must come from workload measurements.

The `elastic` superuser is only a bootstrap/lab administration credential. Applications must use least-privilege roles and scoped API keys, with rotation and delivery through approved secret management; never reuse this credential.

