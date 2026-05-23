# Runbook: Restore a namespace from Velero

When a tenant namespace is lost (accidental deletion, ransomware, corrupted state)
and you need to restore from the last Velero backup.

## Prerequisites

- Velero CLI installed (`velero` ≥ 1.13).
- Kubeconfig for the affected cluster.
- The backup's name (look up via `velero backup get | grep <namespace>`).

## Restore flow (10 min)

```bash
# 1. List available backups, find the most recent for the namespace.
velero backup get --selector velero.io/storage-location=default | grep <tenant-ns>

# 2. Inspect the chosen backup.
velero backup describe <backup-name>

# 3. Confirm the namespace is actually gone or known-bad.
kubectl get ns <tenant-ns>

# 4. Restore.
velero restore create restore-<tenant-ns>-$(date +%Y%m%d%H%M) \
  --from-backup <backup-name> \
  --include-namespaces <tenant-ns> \
  --wait

# 5. Verify pods come back.
kubectl -n <tenant-ns> get pods -w
```

## Cross-cluster (DR) restore

For full prod → prod-dr cluster restore, point `velero` at prod-dr's context first.
The Velero BackupStorageLocation is replicated cross-region.

```bash
kubectl --context prod-dr -n velero get backupstoragelocations
velero --kubeconfig <prod-dr-kc> restore create ...
```

## Verification

- Tenant pods reach Ready.
- The tenant's ExternalSecret reconciles (`kubectl -n <tenant-ns> get externalsecret`).
- The tenant's Ingress's TLS cert is valid (`curl -v https://<tenant-host>`).
- Synthetic monitor for the tenant turns green.

## When NOT to use this

- For state-backend bucket destruction: see [recreate-state-backend.md](./recreate-state-backend.md).
- For platform-level loss (whole cluster gone): the full DR procedure is in `failover-prod-to-dr.md`,
  then restore each tenant namespace per the steps above.
