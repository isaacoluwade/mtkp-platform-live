# Per-environment posture refinement (TODO)

The `environments/{dev,staging,prod,prod-dr}/` directories are wired to the same
ten modules but currently share dev's posture. The per-env differences described
in [Project 9.2's chapters](../../projects/2-aws-mtkp-platform-infrastructure/03-environments/)
have not yet been encoded:

| Knob | dev | staging | prod | prod-dr |
|------|-----|---------|------|---------|
| `nat_strategy` | single | per-az | per-az | per-az |
| `enable_flow_logs` | false | true | true | true |
| `endpoint_public_access` | true | false | false | false |
| `node_group.default.desired_size` | 2 | 3 | 5 | 5 |
| `backup_retention_days` | 30 | 60 | 90 | 90 |
| `secrets.*.replicate_to` | `[]` | `[]` | `["us-west-2"]` | `[]` |
| `ecr.*.replicate_to` | `[]` | `[]` | `["us-west-2"]` | `[]` |
| `velero.dr_region` | null | null | us-west-2 | null |
| `acm.also_in_regions` | `[]` | `[]` | `["us-east-1"]` (for CF) | `["us-east-1"]` |

Refactor: pull these into `variables.tf` with sensible defaults, override
per-env via `terraform.tfvars`. Walk each environment's plan output to confirm
the differences materialize correctly.
