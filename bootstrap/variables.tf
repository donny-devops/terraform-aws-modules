variable "aws_region" {
  description = "The AWS region where state storage and locking resources will be provisioned."
  type        = string
  default     = "us-east-1"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z]{2}(-gov)?-[a-z]+-[0-9]$", var.aws_region))
    error_message = "aws_region must look like an AWS region name (e.g. us-east-1)."
  }
}

variable "bucket_prefix" {
  description = "Prefix used for the S3 state bucket and DynamoDB table name."
  type        = string
  default     = "terraform-state"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,49}$", var.bucket_prefix))
    error_message = "bucket_prefix must be 1-50 characters of lowercase letters, numbers, and hyphens (a random suffix is appended)."
  }
}

variable "lock_table_name" {
  description = "Custom name for the DynamoDB state lock table. If left null, a name is generated using bucket_prefix and random suffix."
  type        = string
  default     = null

  validation {
    condition     = var.lock_table_name == null || can(regex("^[a-zA-Z0-9._-]{3,255}$", var.lock_table_name))
    error_message = "lock_table_name must be 3-255 characters of letters, numbers, dots, underscores, or hyphens, or null."
  }
}

variable "enable_github_oidc" {
  description = "Whether to create the AWS IAM OIDC Provider and Role for GitHub Actions CI/CD."
  type        = bool
  default     = false
}

variable "github_repo" {
  description = "GitHub repository in format 'owner/repo' permitted to assume the deployment role."
  type        = string
  default     = "donny-devops/terraform-aws-modules"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repo))
    error_message = "github_repo must be formatted as 'owner/repo'."
  }
}

variable "tags" {
  description = "Additional tags to apply to all bootstrap resources."
  type        = map(string)
  default     = {}
}
