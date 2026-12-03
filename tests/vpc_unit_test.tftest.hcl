# Tests for modules/vpc using Terraform mock providers

mock_provider "aws" {}

variables {
  name                 = "test-vpc"
  cidr                 = "10.0.0.0/16"
  azs                  = ["us-east-1a", "us-east-1b", "us-east-1c"]
  public_subnet_cidrs  = ["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24", "10.0.12.0/24"]
}

run "validate_vpc_defaults" {
  command = plan

  assert {
    condition     = aws_vpc.this.cidr_block == "10.0.0.0/16"
    error_message = "VPC CIDR should match the cidr input"
  }

  assert {
    condition     = length(aws_subnet.public) == 3 && length(aws_subnet.private) == 3
    error_message = "One public and one private subnet should be created per AZ"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 3 && length(aws_eip.nat) == 3
    error_message = "One NAT gateway (with EIP) per AZ by default"
  }

  assert {
    condition     = length(aws_route_table.private) == 3 && length(aws_route.private_nat) == 3
    error_message = "One private route table and NAT route per AZ by default"
  }
}

run "validate_vpc_single_nat" {
  command = plan

  variables {
    single_nat_gateway = true
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1
    error_message = "Single NAT gateway mode should create exactly one NAT gateway"
  }

  assert {
    condition     = length(aws_route.private_nat) == 3
    error_message = "Every private route table should route through the shared NAT gateway"
  }
}

run "validate_vpc_no_nat" {
  command = plan

  variables {
    enable_nat_gateway = false
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 0 && length(aws_eip.nat) == 0
    error_message = "No NAT gateways or EIPs should exist when NAT is disabled"
  }

  assert {
    condition     = length(aws_route.private_nat) == 0
    error_message = "No NAT routes should exist when NAT is disabled"
  }
}

run "validate_vpc_rejects_cidr_length_mismatch" {
  command = plan

  variables {
    public_subnet_cidrs = ["10.0.0.0/24"]
  }

  expect_failures = [var.public_subnet_cidrs]
}

run "validate_vpc_rejects_invalid_cidr" {
  command = plan

  variables {
    cidr = "10.0.0.0/33"
  }

  expect_failures = [var.cidr]
}

run "validate_vpc_rejects_overlapping_subnets" {
  command = plan

  variables {
    private_subnet_cidrs = ["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"]
  }

  expect_failures = [var.private_subnet_cidrs]
}

run "validate_vpc_rejects_duplicate_cidrs" {
  command = plan

  variables {
    public_subnet_cidrs = ["10.0.0.0/24", "10.0.0.0/24", "10.0.1.0/24"]
  }

  expect_failures = [var.public_subnet_cidrs]
}

run "validate_vpc_rejects_single_nat_without_nat" {
  command = plan

  variables {
    enable_nat_gateway = false
    single_nat_gateway = true
  }

  expect_failures = [var.single_nat_gateway]
}

run "validate_vpc_rejects_bad_az_name" {
  command = plan

  variables {
    azs = ["us-east-1a", "east-1b", "us-east-1c"]
  }

  expect_failures = [var.azs]
}
