mock_provider "aws" {}

variables {
  name                 = "test-vpc"
  azs                  = ["us-east-1a", "us-east-1b"]
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.3.0/24", "10.0.4.0/24"]
}

run "matching_subnet_lengths" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2
    error_message = "Each availability zone should have one public and one private subnet."
  }
}

run "empty_public_subnets" {
  command = plan

  variables {
    public_subnet_cidrs = []
  }

  expect_failures = [aws_vpc.this]
}

run "extra_public_subnets" {
  command = plan

  variables {
    public_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24", "10.0.5.0/24"]
  }

  expect_failures = [aws_vpc.this]
}

run "empty_private_subnets" {
  command = plan

  variables {
    private_subnet_cidrs = []
  }

  expect_failures = [aws_vpc.this]
}

run "extra_private_subnets" {
  command = plan

  variables {
    private_subnet_cidrs = ["10.0.3.0/24", "10.0.4.0/24", "10.0.5.0/24"]
  }

  expect_failures = [aws_vpc.this]
}
