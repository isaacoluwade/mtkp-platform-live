# Onboarding — new platform engineer

You've just joined the platform team. Here's the day-1 walkthrough.

## Prerequisites

- AWS CLI configured with your IAM role assumed.
- Terraform `1.7.x` or newer.
- Access to the `mtkp-platform-live` GitHub repo with at least write permission.
- (Optional) `tflint`, `checkov`, `pre-commit` installed locally.

## First read

1. [`docs/architecture.md`](./architecture.md) — what's in each environment.
2. The ten module READMEs (linked from each `environments/*/main.tf`).
3. The CHANGELOG of every module — what changed recently.

## First change

A safe first PR:

- Bump a module pin in `environments/dev/main.tf` (e.g., `?ref=v1.0.0` → `v1.0.1`).
- Push and open a PR.
- Watch the `Plan` workflow post the diff as a PR comment.
- Get review.
- Merge. Watch `Apply (dev)` run automatically.

## Operational rotation

The team's on-call rotation handles drift issues filed by the nightly job and
alerts from Prometheus AlertManager. See the [runbooks](./runbooks/).

## Common tasks

- Bump module version: edit `environments/<env>/main.tf` pin, PR, merge.
- Add a tenant namespace: that lives in the `platform-config` repo (Project 9.3), not here.
- Add a new KMS key: edit `environments/<env>/main.tf` to add to the `keys` map passed to terraform-aws-kms.
- Add a new ECR repo: same — edit the `repositories` map for terraform-aws-ecr.
