# Tests for modules/wafv2-secops using Terraform mock providers

mock_provider "aws" {}

variables {
  name = "test-waf"
}

run "validate_wafv2_defaults" {
  command = plan

  assert {
    condition     = aws_wafv2_web_acl.secops_acl.scope == "REGIONAL"
    error_message = "Scope should default to REGIONAL"
  }

  assert {
    condition     = length(aws_wafv2_web_acl.secops_acl.rule) == 4
    error_message = "Web ACL should include common, bad-inputs, IP-reputation, and rate-limit rules"
  }

  assert {
    condition     = aws_wafv2_web_acl.secops_acl.rule[3].name == "RateLimitRule" && aws_wafv2_web_acl.secops_acl.rule[3].priority == 4
    error_message = "Rate limit rule should be the last rule (priority 4)"
  }

  assert {
    condition     = aws_wafv2_web_acl.secops_acl.tags["ManagedBy"] == "terraform"
    error_message = "Tags should include the ManagedBy tag"
  }
}

run "validate_wafv2_cloudfront_scope" {
  command = plan

  variables {
    scope = "CLOUDFRONT"
  }

  assert {
    condition     = aws_wafv2_web_acl.secops_acl.scope == "CLOUDFRONT"
    error_message = "Scope should accept CLOUDFRONT"
  }
}

run "validate_wafv2_rejects_low_rate_limit" {
  command = plan

  variables {
    rate_limit = 50
  }

  expect_failures = [var.rate_limit]
}

run "validate_wafv2_rejects_bad_scope" {
  command = plan

  variables {
    scope = "EDGE"
  }

  expect_failures = [var.scope]
}

run "validate_wafv2_rejects_long_name" {
  command = plan

  variables {
    name = replace(format("%0130d", 0), "0", "a")
  }

  expect_failures = [var.name]
}
