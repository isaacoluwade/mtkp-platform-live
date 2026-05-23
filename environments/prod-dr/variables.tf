variable "project" {
  type        = string
  description = "Platform project name. 3-12 chars."
  default     = "mtkp"
}

variable "environment" {
  type        = string
  description = "Environment name."
  default     = "dev"
}

variable "region" {
  type        = string
  description = "Primary AWS region for this environment."
  default     = "us-east-1"
}

variable "vpc_cidr" {
  type        = string
  description = "VPC CIDR for this environment."
  default     = "10.10.0.0/16"
}

variable "cluster_version" {
  type        = string
  description = "EKS Kubernetes version."
  default     = "1.29"
}

variable "platform_domain" {
  type        = string
  description = "Apex DNS zone the platform owns (e.g., dev.mtkp.example.com)."
  default     = "dev.mtkp.example.com"
}
