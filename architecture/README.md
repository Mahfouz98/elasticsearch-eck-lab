# Architecture and production mapping

The lab deliberately runs three identical `mixed` Elasticsearch processes on one K3s worker. Each process is master-eligible and serves data and ingest roles. This gives realistic quorum, rolling-update, replica-allocation, SLM, and restore exercises within the laptop's memory limit. It does **not** provide host, rack, power, kernel, or storage failure-domain HA: loss of the one worker loses all pods and local-path volumes.

```text
Ubuntu host (single failure domain)
├── SeaweedFS S3 :8333 ───────────────┐
└── K3s worker                         │ snapshots (path-style S3)
    ├── elastic-system/ECK operator    │
    └── elasticsearch/lab-es           │
        ├── mixed-0 (m+d+i, 3 GiB) ───┤
        ├── mixed-1 (m+d+i, 3 GiB) ───┤
        └── mixed-2 (m+d+i, 3 GiB) ───┘
            └── one local-path RWO PVC each

Terraform on host ── kubectl port-forward ── HTTPS/verified ECK CA ── lab-es
```

The lab uses preferred pod anti-affinity. Kubernetes may place all three pods on the sole host, while expressing the desired spreading behavior. Production must use multiple Kubernetes workers and `requiredDuringSchedulingIgnoredDuringExecution` anti-affinity on `kubernetes.io/hostname`, separate dedicated masters, at least three data/ingest nodes, an approved production StorageClass, measured sizing, and independent failure domains. See the production reference values file.

SeaweedFS and later FlashBlade are kept behind the same variables: endpoint, bucket, and base path. Credentials remain secure settings in the Elasticsearch keystore. A storage replacement therefore changes inputs and qualification evidence, not the topology or Terraform resource design.

