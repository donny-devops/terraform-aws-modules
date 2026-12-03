# Tests for modules/static-website-cdn using Terraform mock providers

mock_provider "aws" {}

variables {
  name        = "test-site"
  bucket_name = "test-site-assets-01234567"
}

run "validate_static_website_defaults_no_domain" {
  command = plan

  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_acls == true && aws_s3_bucket_public_access_block.this.restrict_public_buckets == true
    error_message = "Bucket must be fully private"
  }

  assert {
    condition     = length(aws_acm_certificate.this) == 0 && length(aws_route53_record.apex) == 0
    error_message = "No DNS or certificate resources should exist without a custom domain"
  }

  assert {
    condition     = aws_cloudfront_distribution.this.viewer_certificate[0].cloudfront_default_certificate == true
    error_message = "CloudFront should use the default certificate when no custom domain is set"
  }

  assert {
    condition     = length(aws_cloudfront_distribution.this.custom_error_response) == 2
    error_message = "Default SPA error responses (403/404) should be configured"
  }

  assert {
    condition     = output.website_url != null
    error_message = "Website URL output must be set"
  }
}

run "validate_static_website_custom_domain" {
  command = plan

  variables {
    domain_name    = "example.com"
    aliases        = ["www.example.com", "cdn.example.com"]
    hosted_zone_id = "Z1234567890ABC"
  }

  assert {
    condition     = length(aws_acm_certificate.this) == 1
    error_message = "An ACM certificate should be created for the custom domain"
  }

  assert {
    condition     = length(aws_route53_record.aliases) == 2 && length(aws_route53_record.aliases_ipv6) == 2
    error_message = "A and AAAA alias records should exist for every alias"
  }

  assert {
    condition     = length(aws_route53_record.apex) == 1 && length(aws_route53_record.apex_ipv6) == 1
    error_message = "Apex A and AAAA records should exist for the custom domain"
  }

  assert {
    condition     = aws_cloudfront_distribution.this.viewer_certificate[0].cloudfront_default_certificate == false
    error_message = "CloudFront should use the custom certificate"
  }

  assert {
    condition     = length(aws_cloudfront_distribution.this.aliases) == 3
    error_message = "Distribution aliases should include the domain and both extra aliases"
  }
}

run "validate_static_website_acm_override" {
  command = plan

  variables {
    domain_name            = "example.com"
    hosted_zone_id         = "Z1234567890ABC"
    create_acm_certificate = false
    acm_certificate_arn    = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012"
  }

  assert {
    condition     = length(aws_acm_certificate.this) == 0
    error_message = "No ACM certificate should be created when an existing ARN is supplied"
  }
}

run "validate_static_website_rejects_uppercase_bucket" {
  command = plan

  variables {
    bucket_name = "MyBucket"
  }

  expect_failures = [var.bucket_name]
}

run "validate_static_website_rejects_bad_price_class" {
  command = plan

  variables {
    price_class = "PriceClass_50"
  }

  expect_failures = [var.price_class]
}

run "validate_static_website_rejects_ttl_inversion" {
  command = plan

  variables {
    default_ttl = 40000
    max_ttl     = 30000
  }

  expect_failures = [var.default_ttl]
}

run "validate_static_website_rejects_error_path_without_slash" {
  command = plan

  variables {
    custom_error_responses = [
      { error_code = 404, response_code = 200, response_page_path = "index.html" }
    ]
  }

  expect_failures = [var.custom_error_responses]
}

run "validate_static_website_rejects_bad_alias" {
  command = plan

  variables {
    aliases = ["not a domain!"]
  }

  expect_failures = [var.aliases]
}

run "validate_static_website_rejects_domain_without_zone" {
  command = plan

  variables {
    domain_name = "example.com"
  }

  expect_failures = [var.domain_name]
}

run "validate_static_website_rejects_short_certificate_arn" {
  command = plan

  variables {
    acm_certificate_arn = "arn:aws:acm:us-west-2:123456789012:certificate/abc"
  }

  expect_failures = [var.acm_certificate_arn]
}
