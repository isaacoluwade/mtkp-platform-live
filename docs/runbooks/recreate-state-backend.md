# Runbook: Recreate the state backend from catastrophic loss

The state backend (S3 bucket + DynamoDB + KMS) has been destroyed and you need
to rebuild it.

## When this applies

- The state bucket was emptied or deleted (operator error, malicious actor).
- The DynamoDB lock table was deleted.
- The KMS key was deleted (after the 30-day deletion window expired).

It does NOT apply when state is just locked (`terraform force-unlock` is the fix)
or when state is out of sync with reality (run `terraform refresh`).

## Pre-conditions

- You have the encrypt-and-committed phase-one tfstate backup, OR
- You can re-create state by importing every resource (slow, painful).

## Recovery — bucket emptied, KMS key intact

S3 versioning is on. Non-current versions live for 90 days.

```bash
# 1. List object versions, identify the latest pre-delete version of terraform.tfstate.
aws s3api list-object-versions \
  --bucket mtkp-platform-use1-state \
  --prefix envs/prod/terraform.tfstate

# 2. Restore the latest non-current version.
aws s3api copy-object \
  --bucket mtkp-platform-use1-state \
  --copy-source "mtkp-platform-use1-state/envs/prod/terraform.tfstate?versionId=<VERSION_ID>" \
  --key envs/prod/terraform.tfstate
```

State recovered. No re-bootstrap needed.

## Recovery — bucket deleted

The bucket itself is gone. Cross-region replication may have a copy.

```bash
# Check DR replica bucket.
aws s3 ls s3://mtkp-platform-use1-state-replica/ --region us-west-2
```

If present, copy back to the primary region after recreating the bucket via
the bootstrap (below).

## Full re-bootstrap — everything is gone

You have the encrypted local `terraform.tfstate` from the original phase-one,
or you're starting from scratch.

```bash
cd scripts/bootstrap

# Reset to a fresh state if needed.
rm -f terraform.tfstate*

# Run phase one to recreate the bucket + table + KMS.
make phase-one
make apply-phase-one

# At this point, the bucket exists but holds none of the env state files.
```

Now you have two options:

### Option A: import each environment's resources back into state

Painful but truthful. For each env, manually import every resource the original
state knew about. Hours per environment.

### Option B: re-apply each environment from scratch

The Terraform config in `environments/*/main.tf` is the source of truth for
desired state. Re-applying recreates the same resources with the same names
(IF the resource names didn't drift) — but it likely **destroys and recreates**
many of them because of the gap between state and reality.

Only do Option B in dev. In prod, Option A is the right answer.

## Prevention

- The state bucket has versioning + lifecycle keeping 90 days of non-current versions.
- Cross-region replication mirrors to us-west-2.
- The phase-one tfstate is encrypted-and-committed via sops/git-crypt.
- KMS key has a 30-day deletion window; deletion is recoverable for 30 days.
- IAM separates "platform admin" from "destroy the state bucket" via SCPs.

All of these together make total loss unlikely.
