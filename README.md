# mtkp-platform-live

The operational heart of the MTKP platform: four AWS environment deployments
(`dev`, `staging`, `prod`, `prod-dr`) composed from the ten modules in the
`terraform-aws-*` module library.

Every change to AWS infrastructure flows through this repo. Plan on PR. Apply
on merge (auto for dev; manual approval gate for prod and prod-dr). Drift
detected nightly.

## Layout

```
mtkp-platform-live/
├── environments/{dev,staging,prod,prod-dr}/   per-env root configs
├── modules/platform-stack/                    optional shared composition
├── scripts/bootstrap/                         one-time state-backend creation
├── docs/runbooks/                             operational docs
└── .github/workflows/                         plan / apply-* / drift-detect
```

## First-time setup

1. Run the bootstrap to create the Terraform state backend. See [`scripts/bootstrap/README.md`](scripts/bootstrap/README.md).
2. Copy the `backend_config_snippet` output into each `environments/*/backend.tf`.
3. Stand up the GitHub OIDC roles using `terraform-aws-iam-platform` (one role per environment).
4. Configure GitHub Environments (`dev`, `staging`, `prod`, `prod-dr`) with the OIDC role ARNs as secrets.
5. Add required reviewers on `prod` and `prod-dr` GitHub Environments.

## Day-2 operations

- Bump a module version: edit `environments/<env>/main.tf`, open a PR. Plan posts as comment. Merge → apply.
- Promote dev → staging → prod: copy the pinned `?ref=v1.x.y` across environments. Same review/approval flow.
- Failover to DR: see [`docs/runbooks/failover-prod-to-dr.md`](docs/runbooks/failover-prod-to-dr.md).
- Recreate destroyed state: see [`docs/runbooks/recreate-state-backend.md`](docs/runbooks/recreate-state-backend.md).

## Architecture

See [`docs/architecture.md`](docs/architecture.md) for the per-environment topology.
