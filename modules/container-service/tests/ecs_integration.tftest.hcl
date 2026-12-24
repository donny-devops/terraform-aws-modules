mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_iam_policy" {
    defaults = {
      arn = "arn:aws:iam::123456789012:policy/test-policy"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/test-role"
    }
  }
}

mock_provider "time" {}

variables {
  name                             = "test-service"
  vpc_id                           = "vpc-12345678"
  subnet_ids                       = ["subnet-11111111"]
  container_port                   = 8080
  target_group_arn                 = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/test-tg/1234567890123456"
  ingress_source_security_group_id = "sg-0123456789abcdef0"
}

run "ecs_container_and_autoscaling" {
  command = apply

  assert {
    condition     = output.services["test-service"].container_definitions["test-service"].container_definition.portMappings[0].containerPort == 8080
    error_message = "The ECS container must expose the configured port."
  }

  assert {
    condition     = length(output.services["test-service"].autoscaling_policies) == 2
    error_message = "CPU and memory autoscaling policies must be created."
  }
}

run "ecs_autoscaling_disabled" {
  command = apply

  variables {
    enable_autoscaling = false
  }

  assert {
    condition     = length(output.services["test-service"].autoscaling_policies) == 0
    error_message = "Disabling autoscaling must remove the scaling policies."
  }
}
