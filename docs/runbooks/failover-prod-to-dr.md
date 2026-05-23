# Runbook: Failover prod → prod-dr

When prod (us-east-1) is unreachable or degraded and you need to shift production
traffic to prod-dr (us-west-2).

## Triggers

- prod EKS API unreachable for > 5 minutes (PagerDuty alert `prod-eks-api-down`).
- prod Route 53 health checks failing for > 3 minutes.
- AWS announces a us-east-1 control-plane event.

## Pre-flight checks (2 min)

1. Confirm prod-dr is healthy: `kubectl --context prod-dr get nodes` shows Ready nodes.
2. Confirm Velero replicated the last 24h of backups: `kubectl --context prod-dr -n velero get backups --sort-by=.metadata.creationTimestamp | tail -5`.
3. Confirm ECR replication is current: `aws ecr describe-image-replication-status --region us-west-2 --repository-name <platform-image>` shows `COMPLETED` for the current prod tag.
4. Confirm the prod-dr ALB is provisioned and healthy.

## Failover (5 min)

The Route 53 failover routing policy will swap traffic automatically when the
prod health check fails. To force it:

```bash
# Identify the prod health check ID:
aws route53 list-health-checks --query 'HealthChecks[?starts_with(Config.FullyQualifiedDomainName, `prod`)].Id' --output text

# Disable the prod health check to force failover:
aws route53 update-health-check \
  --health-check-id <ID> \
  --disabled
```

Within ~60 seconds (the health check interval × 3), Route 53 returns prod-dr's
ALB DNS to clients.

## Post-failover verification (5 min)

1. `curl -s https://api.<platform-domain>/healthz` should return 200 from prod-dr.
2. Synthetic monitors (if configured) pass.
3. Internal Slack post in `#incident-prod-down` with the timestamps.

## Failback

DR is warm-standby, not equal-weight. Failback is a planned operation:

1. Confirm prod is healthy (manual SRE verification).
2. Re-enable the prod health check.
3. Route 53 returns prod's ALB to clients. ~60s propagation.
4. Confirm via synthetics and live traffic.

## Post-incident

- File a postmortem in the team's incident tracker.
- Run the next regular DR drill within 14 days to re-validate the failover path
  using a known-good baseline.
