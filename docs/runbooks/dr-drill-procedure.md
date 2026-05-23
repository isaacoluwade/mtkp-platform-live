# Runbook: Quarterly prod DR drill

The full failover-and-failback exercise against prod, with an audience.
Documented + practiced quarterly.

## Cadence and announcement

- **Cadence**: every 90 days, on the last Friday of the quarter.
- **Notice**: 7 days before the drill, the platform-team-lead posts to `#announcements`:
  the date/time, duration, expected user-visible impact, and the on-call PRs to watch.
- **War room**: 30 minutes before, the platform team joins `#dr-drill-war-room` Slack channel
  + a Zoom for screen-share. Tenants invited as observers.

## Pre-drill checklist (T-30 min)

- [ ] prod-dr nodes are Ready (`kubectl --context prod-dr get nodes`).
- [ ] Velero replicated the last hour (`velero --kubeconfig prod-dr backup get | head -5`).
- [ ] ECR cross-region replication current for current platform tags.
- [ ] prod-dr ALB exists and listed by Route 53 health-check.
- [ ] AlertManager silences set up for the expected pages (avoid waking on-call elsewhere).

## During the drill (T+0 to T+15)

T+0 — Trigger break-prod-drill workflow with `environment: prod`, `duration_minutes: 15`.

T+0 to T+2:30 — Failover. Route 53 health check fails 3× and shifts traffic to prod-dr.
- Verify CloudWatch metric: prod ALB request rate → ~0.
- Verify CloudWatch metric: prod-dr ALB request rate → matches prod's pre-drill baseline.

T+2:30 to T+15 — DR serves the platform.
- Click around 3 key tenant URLs to confirm.
- Verify dashboards (Grafana, the SLO burn-rate dashboard) reflect DR traffic.
- Verify tracing (Tempo) shows DR-region spans.

T+15 — Workflow restores `/healthz`.

T+15 to T+17:30 — Failback. Route 53 sees prod healthy and shifts traffic back.
- Confirm prod request rate climbs.
- Confirm DR drops to ~0.

T+17:30 — Drill complete.

## Post-drill review (within 7 days)

The platform-team-lead schedules a 60-minute review. Pull the artifact (drill-report.md)
from the workflow. Walk through:

- Failover time (target: < 3 min).
- Tenant impact (target: < 5xx blip during DNS propagation).
- Any unexpected errors. Any pages that fired. Any tenant complaints.
- Action items: file as GitHub issues with the `dr-drill-action` label.

## When to escalate

If the drill exposes a real failure (e.g., DR can't serve traffic, Velero restores fail
to materialize tenants, ECR images missing in DR), the lead aborts the drill, writes
a Sev-2 postmortem, and the next drill is scheduled within 30 days to verify the fix.

## See also

- [failover-prod-to-dr.md](./failover-prod-to-dr.md) — the unplanned-failover runbook.
- [`.github/workflows/break-prod-drill.yml`](../../.github/workflows/break-prod-drill.yml) — the automation.
