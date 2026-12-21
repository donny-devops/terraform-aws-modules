terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"

      # ACM certificates for CloudFront must live in us-east-1; callers pass
      # this alias via `providers = { aws.us_east_1 = ... }`.
      configuration_aliases = [aws.us_east_1]
    }
  }
}
