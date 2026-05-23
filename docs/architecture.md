# Platform architecture

The MTKP platform runs four AWS environments composed from ten Terraform modules.

## Environment matrix

| Environment | Region      | Posture       | Auto-apply | Approval gate |
|-------------|-------------|---------------|------------|---------------|
| dev         | us-east-1   | relaxed, 2 AZ | yes        | none          |
| staging     | us-east-1   | prod-like     | yes        | none          |
| prod        | us-east-1   | production    | no         | platform leads |
| prod-dr     | us-west-2   | warm-standby  | no         | platform leads |

## Per-environment resources

Each environment provisions, via the ten module library:

1. **State backend** (terraform-aws-s3-backend) — S3 bucket + DynamoDB lock + KMS, with replication for prod.
2. **KMS keys** (terraform-aws-kms) — customer-managed keys per data class.
3. **VPC** (terraform-aws-vpc) — non-overlapping CIDRs per env.
4. **EKS cluster** (terraform-aws-eks) — control plane + managed node groups + IRSA OIDC.
5. **ECR** (terraform-aws-ecr) — platform images, replicated to DR.
6. **Secrets Manager** (terraform-aws-secrets-manager) — platform secrets, replicated.
7. **IAM platform** (terraform-aws-iam-platform) — IRSA roles + GitHub OIDC deploy roles.
8. **Route 53** (terraform-aws-route53) — DNS zones + failover records.
9. **ACM** (terraform-aws-acm) — TLS certs with DNS validation.
10. **Velero backend** (terraform-aws-velero-backend) — backup bucket + IRSA role.

## DR posture

- prod runs in us-east-1; prod-dr is a warm standby in us-west-2.
- S3 cross-region replication on state, ECR, secrets, Velero buckets.
- KMS multi-region keys so encrypted-at-rest data is decryptable in DR.
- Route 53 DNS failover health-check-driven; primary record points at us-east-1 ALB,
  secondary at us-west-2 ALB. Health-check failure flips traffic.

## CIDR plan

| Env       | VPC CIDR        | Public        | Private       | Intra (pods)   |
|-----------|-----------------|---------------|---------------|----------------|
| dev       | 10.10.0.0/16    | 10.10.0.0/20  | 10.10.16.0/20 | 10.10.64.0/18  |
| staging   | 10.20.0.0/16    | 10.20.0.0/20  | 10.20.16.0/20 | 10.20.64.0/18  |
| prod      | 10.30.0.0/16    | 10.30.0.0/20  | 10.30.16.0/20 | 10.30.64.0/18  |
| prod-dr   | 10.40.0.0/16    | 10.40.0.0/20  | 10.40.16.0/20 | 10.40.64.0/18  |

Non-overlapping by design so VPC peering / Transit Gateway is possible later.
