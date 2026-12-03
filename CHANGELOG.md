# Changelog

All notable changes to the Terraform AWS Modules collection will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added
- Tailored CONTRIBUTING.md for Terraform conventions
- Polished README with clearer structure and MIT license confirmation
- Input validation across all modules: serverless-api (Lambda memory/timeout, DynamoDB key types, billing mode capacities, GSI shape, REST requires functions), static-website-cdn (domain/alias format, ACM/WAF ARN format, custom error response shape), vpc (AZ format, duplicate/overlapping subnet CIDRs, single NAT requires NAT), wafv2-secops (name length), bootstrap (region, bucket prefix, lock table, GitHub repo), environments (CIDR, container port, certificate ARN)
- Unit test suites for serverless-api, static-website-cdn, vpc, and wafv2-secops (previously untested), plus `expect_failures` cases proving the new validation rules reject bad input
- `AWSManagedRulesAmazonIpReputationList` managed rule in wafv2-secops (the description already promised IP reputation protection) and IPv6 (AAAA) alias records in static-website-cdn

### Fixed
- `modules/container-service`: `security_group_ids` input was declared but never passed to the ECS service; it now attaches extra security groups to the task ENIs
- `modules/container-service`, `modules/static-website-cdn`: variable validation blocks reference other variables, which requires Terraform 1.10+ — `required_version` raised accordingly and CI toolchain bumped from 1.7.5 to 1.10.5 (these modules failed `terraform validate` on the pinned version)
- `modules/serverless-api`: `data "aws_region" "current"` moved from outputs.tf to main.tf; missing name/stage/CORS validations added
- README repository structure and requirements updated to match the actual layout

## [Initial] - 2026-03-29

### Added
- Core modules for networking (VPC, subnets, endpoints), security (IAM roles/policies, security groups), compute (EC2, ASG, ECS), storage (S3, RDS, DynamoDB), and observability (CloudWatch)
- Example root modules (single-vpc, ecs-service, static-site-s3-cloudfront)
- Environment structure for dev/stage/prod
- Security hygiene workflow
