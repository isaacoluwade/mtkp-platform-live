# Bootstrap

One-time creation of the Terraform state backend (S3 bucket + DynamoDB lock
table + KMS key + optional cross-region replica). Consumes `terraform-aws-s3-backend`.

## When to run this

Once, when standing up the platform for the first time. Again only if the state
backend has been catastrophically destroyed and needs to be recreated from
scratch — see [the recreate-state-backend runbook](../../docs/runbooks/recreate-state-backend.md).

## Two-phase apply

The bootstrap is the chicken-and-egg of Terraform: you need a state backend to
manage the state backend. We resolve it with two phases.

```bash
cd scripts/bootstrap

# Phase 1 — creates the bucket and lock table with a local state file.
make phase-one
make apply-phase-one

# Phase 2 — switches to the S3 backend and migrates the local state into it.
make phase-two
# Run the printed `terraform init -migrate-state ...` command.
make verify
```

About 15 minutes including plan inspection. Most of the time is reviewing the
phase-one plan to confirm the bucket name, KMS rotation, replication settings.

After phase two completes, the local `terraform.tfstate` becomes a recovery
backup. Encrypt it (sops or git-crypt) before committing if you want a
recovery artifact; otherwise rely on the S3 bucket's own versioning.

## Outputs

After apply, `terraform output backend_config_snippet` prints the exact
`backend "s3" {}` block to paste into each environment's `backend.tf`.
