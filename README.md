# Terraform AWS Modules

[![Security Hygiene](https://github.com/donny-devops/terraform-aws-modules/actions/workflows/security-hygiene.yml/badge.svg)](https://github.com/donny-devops/terraform-aws-modules/actions/workflows/security-hygiene.yml)
[![Terraform](https://img.shields.io/badge/Terraform-%E2%89%A51.9-7B42BC?logo=terraform&logoColor=white)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-Cloud-232F3E?logo=amazonaws&logoColor=white)](https://aws.amazon.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

A collection of **reusable, opinionated Terraform modules** for provisioning AWS infrastructure in a consistent, composable way.

## Overview

This repository provides building blocks for common AWS primitives (networking, compute, storage, security, and observability) so that environments can be created quickly with minimal repetition and strong defaults.

Each module aims to be:
- **Composable** — small, focused building blocks that can be combined
- **Configurable** — sane defaults with overrideable inputs
- **Secure-by-default** — least-privilege IAM, encryption, logging, and tagging
- **Documented** — clear input/output variables and examples

## Goals

- Standardize AWS infrastructure across projects and environments
- Reduce copy-paste Terraform code and module drift
- Encourage best practices around IAM, networking, logging, and tagging
- Make it easy to spin up dev/stage/prod with minimal changes

## Repository Structure

```
terraform-aws-modules/
├── bootstrap/                  # S3 remote state + DynamoDB lock table, optional GitHub OIDC deploy role
├── modules/
│   ├── container-service/      # ECS Fargate service behind an existing ALB target group
│   ├── serverless-api/         # Lambda + API Gateway (HTTP or REST) + DynamoDB tables
│   ├── static-website-cdn/     # Private S3 origin + CloudFront (OAC), optional ACM/Route53
│   ├── vpc/                    # Multi-AZ VPC with public/private subnets and NAT
│   └── wafv2-secops/           # WAFv2 web ACL with managed rule groups
├── environments/
│   ├── dev/                    # VPC + ALB + ECS + RDS reference stack (single NAT)
│   └── prod/                   # Same stack with HA settings (multi-AZ RDS, more tasks)
├── examples/complete/          # Composes vpc + serverless-api + static-website-cdn
├── tests/validate_terraform.py # Lightweight static HCL sanity check
└── docs/ARCHITECTURE_AND_OPERATIONS.md
```

Native `terraform test` suites live next to the configuration they test
(`bootstrap/tests/`, `modules/container-service/tests/`, `environments/dev/tests/`)
and use mock providers, so they need no AWS credentials.

## Requirements

- Terraform CLI **1.9+** (modules use cross-variable `validation` blocks); the production environment requires **1.11.1+**
- AWS provider 5.x
- AWS credentials only for `plan`/`apply` (not for `validate` or `test`)
- Optional: `tflint`, `trivy`

## Quickstart

1. Bootstrap remote state (once per account):

   ```bash
   cd bootstrap
   terraform init
   terraform apply -var="aws_region=us-east-1"
   ```

   Or run `bootstrap/bootstrap-backend.sh <region> <bucket-prefix>`, which also writes
   the backend configuration for the environment roots.

2. Deploy an environment:

   ```bash
   cd environments/dev
   cp terraform.tfvars.example terraform.tfvars   # edit values
   terraform init
   terraform plan
   ```

3. Consume a module from another repository (pin a tag or commit):

   ```hcl
   module "vpc" {
     source = "git::https://github.com/donny-devops/terraform-aws-modules.git//modules/vpc?ref=<tag-or-sha>"

     name                 = "app-dev"
     cidr                 = "10.0.0.0/16"
     azs                  = ["us-east-1a", "us-east-1b"]
     public_subnet_cidrs  = ["10.0.0.0/24", "10.0.1.0/24"]
     private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]
   }
   ```

   See each module's `variables.tf` for the full input list and `examples/complete`
   for a composed example.

## CI/CD

| Workflow | Purpose |
| --- | --- |
| `ci.yml` | `terraform fmt`, TFLint, `terraform validate` for every root/module, `terraform test`, Trivy IaC scan, Gitleaks |
| `deploy.yml` | OIDC-authenticated plan on PRs, apply to dev on `main`, manual prod apply behind the `production` environment. Requires the `AWS_OIDC_ROLE_ARN` secret (output of `bootstrap` with `enable_github_oidc = true`). |
| `security-hygiene.yml` | Grep-based guard against committed keys and tokens |

## Development

```bash
terraform fmt -recursive
tflint --init && tflint --recursive

# Validate / test a single root or module
cd modules/container-service
terraform init -backend=false
terraform validate
terraform test
```

## License

MIT. See [LICENSE](LICENSE).
