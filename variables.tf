variable "aws_region" {
  description = "AWS region for Terraform resources and AWS Config"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Resource naming prefix"
  type        = string
  default     = "mercor-task-ueju0c28"
}

variable "github_repository" {
  description = "GitHub repository in owner/repo format"
  type        = string
  default     = "henro4niger/iam-permission-oidc-trust"
}

variable "allowed_branch_ref" {
  description = "Git ref allowed by the OIDC subject condition"
  type        = string
  default     = "refs/heads/main"
}

variable "artifact_bucket_name" {
  description = "S3 bucket name for deployment artifacts"
  type        = string
}

variable "config_bucket_name" {
  description = "S3 bucket name for AWS Config snapshots and history"
  type        = string
}

variable "max_access_key_age_days" {
  description = "Maximum allowed age in days for IAM access keys"
  type        = number
  default     = 90
}

variable "enable_auto_remediation" {
  description = "Whether AWS Config remediation runs automatically"
  type        = bool
  default     = false
}