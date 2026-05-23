output "vpc_id" {
  description = "VPC ID for dev."
  value       = module.vpc.vpc_id
}

output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS API endpoint."
  value       = module.eks.cluster_endpoint
}

output "oidc_provider_url" {
  description = "EKS OIDC provider URL (for IRSA)."
  value       = module.eks.oidc_provider_url
}

output "platform_kms_key_arn" {
  description = "Platform-data CMK ARN."
  value       = module.kms_platform.key_arn
}

output "velero_bucket" {
  description = "Velero backup bucket name."
  value       = module.velero.bucket_name
}

output "velero_role_arn" {
  description = "Velero IRSA role ARN (annotate the Velero ServiceAccount with this)."
  value       = module.velero.iam_role_arn
}

output "irsa_role_arns" {
  description = "Map of platform IRSA role names → ARNs. Annotate ServiceAccounts in Helm values with these."
  value       = module.iam_platform.irsa_role_arns
}

output "ecr_repository_urls" {
  description = "Map of platform ECR repository name → URL."
  value       = module.ecr.repository_urls
}

output "platform_domain" {
  description = "Apex DNS for this environment."
  value       = var.platform_domain
}

output "wildcard_certificate_arn" {
  description = "ACM ARN for the *.platform_domain certificate."
  value       = module.acm.certificate_arns["wildcard"]
}
