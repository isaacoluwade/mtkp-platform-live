# Platform on-call

## Rotation

- **Schedule**: weekly, Mon 09:00 to Mon 09:00 (UTC).
- **Primary**: one platform-team engineer takes pager.
- **Secondary**: the previous week's primary, on backup.
- **Escalation**: platform-team-lead, then VP of Engineering.

PagerDuty schedule: `Platform Primary` and `Platform Secondary`.

## What pages

The alerts that page the on-call (live in `platform-config/platform-addons/kube-prometheus-stack/`):

- `PlatformEKSAPIDown` (severity: critical) — EKS API unreachable > 5 min.
- `PlatformIngressDown` (severity: critical) — All cluster Ingresses returning 5xx > 3 min.
- `TenantSLOFastBurnRate` (severity: high) — A tenant SLO is burning > 14x.
- `VeleroBackupFailed` (severity: high) — A scheduled backup failed > 1h ago.
- `CertManagerCertExpiringSoon` (severity: medium) — Cert renewal failing < 14 days remaining.
- `ECRReplicationLag` (severity: medium) — Cross-region image replication > 30 min behind.

What does NOT page (handled by Slack notification or auto-recovery):

- Pod restarts (handled by Kubernetes).
- Single-instance failures within an addon DaemonSet.
- Single-replica failures in HA deployments.
- Tenant workload failures (tenants own their pager).

## When paged

1. Open PagerDuty. Click the alert → "View Runbook" link.
2. The runbook tells you what to check. Start there.
3. If unsure: escalate to secondary. Don't make speculative changes.
4. Acknowledge in PagerDuty when you start working.
5. Resolve in PagerDuty when the alert clears.

## After-action

Every page generates an incident in the team's incident tracker. Post-incident
review within 5 business days for Sev-1, 14 for Sev-2.

## Useful runbooks

- [failover-prod-to-dr.md](./runbooks/failover-prod-to-dr.md)
- [restore-from-velero.md](./runbooks/restore-from-velero.md)
- [recreate-state-backend.md](./runbooks/recreate-state-backend.md)
- [dr-drill-procedure.md](./runbooks/dr-drill-procedure.md)
