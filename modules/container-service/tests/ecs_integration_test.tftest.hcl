mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name                             = "test-service"
  vpc_id                           = "vpc-12345678"
  subnet_ids                       = ["subnet-11111111"]
  target_group_arn                 = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/test-tg/1234567890123456"
  ingress_source_security_group_id = "sg-0123456789abcdef0"
}

run "verify_service_plan" {
  command = plan

  assert {
    condition     = module.ecs.services["test-service"].container_definitions["test-service"].container_definition.portMappings[0].containerPort == 80
    error_message = "The ECS container must expose port 80."
  }

  assert {
    condition     = length(module.ecs.services["test-service"].autoscaling_policies) == 2
    error_message = "Autoscaling policies must be created when enabled."
  }
}

run "disable_autoscaling" {
  command = plan

  variables {
    enable_autoscaling = false
  }

  assert {
    condition     = length(module.ecs.services["test-service"].autoscaling_policies) == 0
    error_message = "Autoscaling policies must not be created when disabled."
  }
}
