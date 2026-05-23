locals {
  module_ref = "v1.0.0"
}

# ----------------------------------------------------------------------------
# KMS — customer-managed keys per data class
# ----------------------------------------------------------------------------

module "kms_platform" {
  source = "git::https://github.com/example/terraform-aws-kms.git?ref=${local.module_ref}"

  providers = {
    aws    = aws
    aws.dr = aws.dr
  }

  project     = var.project
  environment = var.environment
  region      = var.region
  purpose     = "platform"
  description = "Platform-data CMK (ECR, Secrets Manager, EKS envelope encryption)."

  service_principals = [
    "ecr.amazonaws.com",
    "secretsmanager.amazonaws.com",
    "logs.amazonaws.com",
  ]
}

module "kms_velero" {
  source = "git::https://github.com/example/terraform-aws-kms.git?ref=${local.module_ref}"

  providers = {
    aws    = aws
    aws.dr = aws.dr
  }

  project     = var.project
  environment = var.environment
  region      = var.region
  purpose     = "velero"
  description = "Velero backup bucket encryption key."
}

# ----------------------------------------------------------------------------
# VPC
# ----------------------------------------------------------------------------

module "vpc" {
  source = "git::https://github.com/example/terraform-aws-vpc.git?ref=${local.module_ref}"

  project          = var.project
  environment      = var.environment
  region           = var.region
  vpc_cidr         = var.vpc_cidr
  nat_strategy     = "single" # dev is single-NAT to save cost
  enable_flow_logs = false    # dev skips flow logs
}

# ----------------------------------------------------------------------------
# EKS
# ----------------------------------------------------------------------------

module "eks" {
  source = "git::https://github.com/example/terraform-aws-eks.git?ref=${local.module_ref}"

  project                        = var.project
  environment                    = var.environment
  region                         = var.region
  vpc_id                         = module.vpc.vpc_id
  private_subnet_ids             = module.vpc.private_subnet_ids
  intra_subnet_ids               = module.vpc.intra_subnet_ids
  vpc_endpoint_security_group_id = module.vpc.vpc_endpoint_security_group_id
  cluster_version                = var.cluster_version
  kms_key_arn                    = module.kms_platform.key_arn

  endpoint_public_access  = true # relaxed for dev
  endpoint_private_access = true

  node_groups = {
    default = {
      instance_types = ["m6i.large"]
      min_size       = 2
      desired_size   = 2
      max_size       = 4
      capacity_type  = "ON_DEMAND"
      labels         = { "platform.mtkp/pool" = "general" }
    }
  }
}

# ----------------------------------------------------------------------------
# ECR — platform image repos
# ----------------------------------------------------------------------------

module "ecr" {
  source = "git::https://github.com/example/terraform-aws-ecr.git?ref=${local.module_ref}"

  project     = var.project
  environment = var.environment
  region      = var.region
  kms_key_arn = module.kms_platform.key_arn

  repositories = {
    "platform/tenant-rbac-controller" = {
      name                = "platform/tenant-rbac-controller"
      immutable_tags      = true
      scan_on_push        = true
      enhanced_scan       = false
      cross_account_pull  = []
      cross_account_push  = []
      expire_untagged_days = 14
      expire_old_versions = 30
      replicate_to        = []
    }
    "platform/secret-distribution-operator" = {
      name                = "platform/secret-distribution-operator"
      immutable_tags      = true
      scan_on_push        = true
      enhanced_scan       = false
      cross_account_pull  = []
      cross_account_push  = []
      expire_untagged_days = 14
      expire_old_versions = 30
      replicate_to        = []
    }
  }
}

# ----------------------------------------------------------------------------
# Secrets Manager
# ----------------------------------------------------------------------------

module "secrets" {
  source = "git::https://github.com/example/terraform-aws-secrets-manager.git?ref=${local.module_ref}"

  providers = {
    aws    = aws
    aws.dr = aws.dr
  }

  project     = var.project
  environment = var.environment
  region      = var.region
  kms_key_arn = module.kms_platform.key_arn

  secrets = {
    "platform/argocd-admin" = {
      description           = "ArgoCD initial admin password seed."
      recovery_window_days  = 7
      replicate_to          = []
      cross_account_read_arns = []
    }
  }
}

# ----------------------------------------------------------------------------
# Route 53 + ACM
# ----------------------------------------------------------------------------

module "route53" {
  source = "git::https://github.com/example/terraform-aws-route53.git?ref=${local.module_ref}"

  providers = {
    aws    = aws
    aws.dr = aws.dr
  }

  project           = var.project
  environment       = var.environment
  region            = var.region
  public_zone_name  = var.platform_domain
  private_zone_name = "internal.${var.platform_domain}"
  vpc_ids           = [module.vpc.vpc_id]
}

module "acm" {
  source = "git::https://github.com/example/terraform-aws-acm.git?ref=${local.module_ref}"

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }

  project          = var.project
  environment      = var.environment
  region           = var.region
  public_zone_id   = module.route53.public_zone_id
  public_zone_name = module.route53.public_zone_name

  certificates = {
    wildcard = {
      domain_name               = "*.${var.platform_domain}"
      subject_alternative_names = [var.platform_domain]
      also_in_regions           = []
    }
  }
}

# ----------------------------------------------------------------------------
# IAM platform (IRSA + GitHub OIDC)
# ----------------------------------------------------------------------------

module "iam_platform" {
  source = "git::https://github.com/example/terraform-aws-iam-platform.git?ref=${local.module_ref}"

  project                = var.project
  environment            = var.environment
  region                 = var.region
  eks_oidc_provider_arn  = module.eks.oidc_provider_arn
  eks_oidc_provider_url  = module.eks.oidc_provider_url

  irsa_roles = {
    "aws-load-balancer-controller" = {
      service_account_namespace = "kube-system"
      service_account_name      = "aws-load-balancer-controller"
      managed_policy_arns       = []
      inline_policy_arns        = []
    }
    "external-secrets" = {
      service_account_namespace = "external-secrets"
      service_account_name      = "external-secrets"
      managed_policy_arns       = []
      inline_policy_arns        = []
    }
    "external-dns" = {
      service_account_namespace = "external-dns"
      service_account_name      = "external-dns"
      managed_policy_arns       = []
      inline_policy_arns        = []
    }
    "karpenter" = {
      service_account_namespace = "karpenter"
      service_account_name      = "karpenter"
      managed_policy_arns       = []
      inline_policy_arns        = []
    }
    "cert-manager" = {
      service_account_namespace = "cert-manager"
      service_account_name      = "cert-manager"
      managed_policy_arns       = []
      inline_policy_arns        = []
    }
  }

  github_actions_roles = {
    "platform-config-deploy" = {
      github_subject_patterns = ["repo:my-org/platform-config:ref:refs/heads/main"]
      managed_policy_arns     = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
      inline_policy_arns      = []
    }
  }
}

# ----------------------------------------------------------------------------
# Velero backend
# ----------------------------------------------------------------------------

module "velero" {
  source = "git::https://github.com/example/terraform-aws-velero-backend.git?ref=${local.module_ref}"

  providers = {
    aws    = aws
    aws.dr = aws.dr
  }

  project               = var.project
  environment           = var.environment
  region                = var.region
  oidc_provider_arn     = module.eks.oidc_provider_arn
  oidc_provider_url     = module.eks.oidc_provider_url
  kms_key_arn           = module.kms_velero.key_arn
  velero_namespace      = "velero"
  velero_service_account = "velero"
  backup_retention_days = 30 # dev: shorter retention
}
