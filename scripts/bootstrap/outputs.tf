output "bucket_name" {
  description = "State bucket name. Set this as the bucket in environments/*/backend.tf."
  value       = module.state_backend.bucket_name
}

output "bucket_arn" {
  description = "State bucket ARN."
  value       = module.state_backend.bucket_arn
}

output "lock_table_name" {
  description = "DynamoDB lock table name."
  value       = module.state_backend.lock_table_name
}

output "kms_key_arn" {
  description = "KMS key ARN for the state bucket."
  value       = module.state_backend.kms_key_arn
}

output "kms_key_alias" {
  description = "KMS key alias for the state bucket."
  value       = module.state_backend.kms_key_alias
}

output "backend_config_snippet" {
  description = "Paste this into environments/*/backend.tf."
  value       = <<-EOT
    terraform {
      backend "s3" {
        bucket         = "${module.state_backend.bucket_name}"
        key            = "envs/<env-name>/terraform.tfstate"
        region         = "${var.region}"
        dynamodb_table = "${module.state_backend.lock_table_name}"
        kms_key_id     = "${module.state_backend.kms_key_alias}"
        encrypt        = true
      }
    }
  EOT
}
