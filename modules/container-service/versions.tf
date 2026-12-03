terraform {
  # 1.10+ is required: variable validation blocks below reference other
  # variables (e.g. max_capacity), which only became stable in 1.10.
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0, < 6.0.0"
    }
  }
}
