variable "region" {
  type        = string
  description = "Primary AWS region. The state bucket lives here."

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.region))
    error_message = "region must be a valid AWS region (e.g., us-east-1)."
  }
}

variable "dr_region" {
  type        = string
  description = "DR region for cross-region replication. null disables replication."
  default     = null
}
