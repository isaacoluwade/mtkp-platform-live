# mtkp-platform-live

The operational heart of the MTKP platform: four AWS environment deployments
(`dev`, `staging`, `prod`, `prod-dr`) composed from the ten modules in the
`terraform-aws-*` module library.

Every change to AWS infrastructure flows through this repo. Plan on PR.
Apply on merge — auto for `dev`, manual approval gate for `prod` and `prod-dr`.
Drift detected nightly. Disaster recovery is a tagged commit.

> **Status**: production-grade design exhibit. Mirrors the structure of a
> multi-region Terraform platform I operate at enterprise scale (Azure side
> at $employer, AWS shape here).

---

## Why this structure

Multi-environment Terraform tends to fall into two failure modes:

1. **One root module per environment** with diverging code paths and
   "we'll re-promote it next quarter" comments that age into permanent
   drift between dev and prod.
2. **A monorepo of cleverness** — workspace selectors, conditional
   `count` shenanigans, environment-aware locals — that collapses the
   moment anyone needs to do something dev-only.

This repo picks a third path: **four sibling root configs, identical in
shape, parameterized by pinned module versions.** The module library
(`terraform-aws-*`) is where logic lives. The live repo composes versions.
Promotion is a pinned-ref change in one file.

## The promotion model

```
   ┌─────┐       ┌────────┐       ┌──────┐       ┌────────┐
   │ dev │ ────► │staging │ ────► │ prod │ ─────►│prod-dr │
   └─────┘       └────────┘       └──────┘       └────────┘
     │             │                │               │
     │ auto-apply  │ auto-apply     │ manual gate   │ manual gate
     │ on merge    │ on merge       │ + 2 reviewers │ + 2 reviewers
     │             │                │               │
     │             │                ▼               ▼
     │             │            ┌──────────────────────┐
     │             │            │ prod & prod-dr stay  │
     │             │            │ version-locked. DR   │
     │             │            │ failover = a PR.     │
     │             │            └──────────────────────┘
```

A new module version travels:

1. Author bumps `terraform-aws-foo` and tags `v1.4.0`.
2. PR against `environments/dev/main.tf` flipping `?ref=v1.3.0` → `?ref=v1.4.0`.
3. CI plans on the PR; comment surfaces the diff. Merge → auto-apply on dev.
4. After dev soaks, second PR promotes the same change to `staging`. Same
   shape. Same `terraform plan` semantics. Same review path.
5. Prod and prod-dr each get their own PR with the manual approval gate.

Promotion is **the same operation as any other change**. No special "deploy"
workflow, no rituals.

## The drift model

Nightly the `drift-detect.yml` workflow runs `terraform plan` against every
environment with `TF_IN_AUTOMATION=true`. Any non-empty plan opens a GitHub
Issue tagged `drift` and pings the on-call channel. The plan output is
attached as an artifact.

The contract: **drift is a bug**. The owning engineer either applies the
drift (someone made a real change that wasn't in code) or reverts the live
state (someone changed it out-of-band). The drift issue stays open until
the next nightly plan is clean.

## Authentication — no long-lived AWS keys anywhere

GitHub Actions assumes a per-environment IAM role via **OIDC federation**.
Trust policy on each role pins the GitHub repo, the environment, and the
ref pattern. The workflow has no `AWS_ACCESS_KEY_ID` secret to leak.

```yaml
# .github/workflows/apply-prod.yml (excerpt)
permissions:
  id-token: write          # required for OIDC
  contents: read
jobs:
  apply:
    environment: prod      # surfaces the required reviewers gate
    steps:
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::123456789012:role/gha-terraform-prod
          aws-region: us-east-1
```

Role bootstrapping is itself handled by the `terraform-aws-iam-platform`
module so the OIDC trust policy is version-controlled, reviewable, and
identical across environments.

## Layout

```
mtkp-platform-live/
├── environments/
│   ├── dev/                      # remote state, providers, module composition
│   ├── staging/                  # same shape, different pinned refs
│   ├── prod/                     # same shape, prod refs + safer defaults
│   └── prod-dr/                  # same shape, secondary region
│
├── scripts/                      # one-time bootstrap + operational helpers
│                                 # (state-backend creation, etc.)
│
├── tools/                        # ad-hoc utilities for platform ops
│
├── docs/                         # architecture + runbooks
│   └── runbooks/                 # failover, state recovery, etc.
│
└── .github/workflows/            # plan / apply-{env} / drift-detect
```

## First-time setup

1. Run the bootstrap to create the Terraform state backend.
2. Copy the `backend_config_snippet` output into each
   `environments/*/backend.tf`.
3. Stand up the GitHub OIDC roles using `terraform-aws-iam-platform`
   (one role per environment).
4. Configure GitHub Environments (`dev`, `staging`, `prod`, `prod-dr`)
   with the OIDC role ARNs as secrets.
5. Add required reviewers on `prod` and `prod-dr` GitHub Environments.

After step 5, every subsequent change to AWS infrastructure goes through
PR → plan → review → merge → apply. No SSH to a Terraform host. No local
`terraform apply` from someone's laptop.

## Day-2 operations

| Task | How |
|---|---|
| Bump a module version | Edit `environments/<env>/main.tf`. Open PR. Plan posts as comment. Merge → apply. |
| Promote `dev → staging → prod` | Copy the pinned `?ref=v1.x.y` across environments via PR. Same review flow each time. |
| Roll back | Revert the version-bump PR. Same plan/apply path — no special "rollback" path. |
| Apply hot-fix to prod skipping staging | Allowed but discouraged. Open a `prod`-only PR; second reviewer asks "why are we skipping staging?" in review. |
| Recover from drift | Issue auto-opened by `drift-detect.yml`. Close the loop by either applying or reverting; nightly verifies. |
| Failover to DR | See [`docs/runbooks/`](docs/runbooks/). |
| Recreate destroyed state | See [`docs/runbooks/`](docs/runbooks/). |
| Bootstrap a new environment | Copy `environments/staging/` as the template. Update backend key, region, pinned refs, GitHub Environment secrets. |

## Disaster recovery — failover is a tagged commit

`prod-dr` is a fully-deployed secondary region kept passive. Failover is
**deliberately undramatic**:

1. Declare disaster.
2. Open the `prod-dr` environment PR pre-staged in the runbook —
   flips DNS weight from prod → prod-dr.
3. Merge. Apply gate fires. DR cluster takes traffic.
4. Recovery: same shape in reverse once prod is healthy.

Measured failover in the runbook is a target of **< 15 minutes** from PR
merge to first request served from DR. Tested quarterly.

## Architecture

See [`docs/`](docs/) for the per-environment topology — VPC layout,
AZ distribution, ALB / TG / ASG composition, RDS multi-AZ posture, S3
cross-region replication, IAM boundary policy, and the cross-region DNS
strategy.

## License

MIT.
