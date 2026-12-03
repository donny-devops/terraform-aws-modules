# Tests for modules/serverless-api using Terraform mock providers

mock_provider "aws" {}
mock_provider "archive" {}

variables {
  name = "test-api"

  lambda_functions = {
    items = {
      handler    = "index.handler"
      runtime    = "python3.12"
      source_dir = "./lambda/items"
      http_route = "GET /items"
    }
  }

  dynamodb_tables = {
    items = {
      hash_key      = "PK"
      hash_type     = "S"
      range_key     = "SK"
      range_type    = "S"
      ttl_attribute = "ExpiresAt"
    }
  }
}

run "validate_serverless_api_http_defaults" {
  command = plan

  assert {
    condition     = length(aws_lambda_function.this) == 1
    error_message = "One Lambda function should be created per lambda_functions entry"
  }

  assert {
    condition     = aws_lambda_function.this["items"].function_name == "test-api-items"
    error_message = "Lambda function name should combine the name prefix and key"
  }

  assert {
    condition     = length(aws_dynamodb_table.this) == 1
    error_message = "One DynamoDB table should be created per dynamodb_tables entry"
  }

  assert {
    condition     = aws_dynamodb_table.this["items"].name == "test-api-items"
    error_message = "DynamoDB table name should combine the name prefix and key"
  }

  assert {
    condition     = aws_lambda_function.this["items"].environment[0].variables["DYNAMODB_TABLE_ITEMS"] == "test-api-items"
    error_message = "Table name should be injected as DYNAMODB_TABLE_<KEY> environment variable"
  }

  assert {
    condition     = length(aws_apigatewayv2_api.http) == 1 && length(aws_api_gateway_rest_api.rest) == 0
    error_message = "HTTP api_type should create an HTTP API and no REST API"
  }

  assert {
    condition     = length(aws_apigatewayv2_route.http) == 1
    error_message = "One HTTP route should exist for the function with http_route set"
  }

  assert {
    condition     = aws_lambda_function.this["items"].memory_size == 128 && aws_lambda_function.this["items"].timeout == 30
    error_message = "Lambda memory and timeout should use module defaults"
  }
}

run "validate_serverless_api_rest_type" {
  command = plan

  variables {
    api_type = "REST"

    lambda_functions = {
      b = { handler = "index.handler", runtime = "python3.12", source_dir = "./lambda/b" }
      a = { handler = "index.handler", runtime = "python3.12", source_dir = "./lambda/a" }
    }

    dynamodb_tables = {}
  }

  assert {
    condition     = length(aws_api_gateway_rest_api.rest) == 1 && length(aws_apigatewayv2_api.http) == 0
    error_message = "REST api_type should create a REST API and no HTTP API"
  }

  assert {
    condition     = length(aws_lambda_permission.apigw_rest) == 2
    error_message = "Every Lambda should get an invoke permission for the REST API"
  }

  assert {
    condition     = length(aws_lambda_permission.apigw_http) == 0
    error_message = "HTTP invoke permissions should not exist for REST APIs"
  }

  assert {
    condition     = length(aws_lambda_function.this) == 2
    error_message = "Both declared Lambda functions should be created"
  }
}

run "validate_serverless_api_rejects_low_memory" {
  command = plan

  variables {
    lambda_functions = {
      items = { handler = "index.handler", runtime = "python3.12", source_dir = "./x", memory_mb = 64 }
    }
    dynamodb_tables = {}
  }

  expect_failures = [var.lambda_functions]
}

run "validate_serverless_api_rejects_long_timeout" {
  command = plan

  variables {
    lambda_functions = {
      items = { handler = "index.handler", runtime = "python3.12", source_dir = "./x", timeout_sec = 901 }
    }
    dynamodb_tables = {}
  }

  expect_failures = [var.lambda_functions]
}

run "validate_serverless_api_rejects_empty_handler" {
  command = plan

  variables {
    lambda_functions = {
      items = { handler = " ", runtime = "python3.12", source_dir = "./x" }
    }
    dynamodb_tables = {}
  }

  expect_failures = [var.lambda_functions]
}

run "validate_serverless_api_rejects_bad_key_type" {
  command = plan

  variables {
    dynamodb_tables = {
      items = { hash_key = "PK", hash_type = "X" }
    }
  }

  expect_failures = [var.dynamodb_tables]
}

run "validate_serverless_api_rejects_range_key_without_type" {
  command = plan

  variables {
    dynamodb_tables = {
      items = { hash_key = "PK", hash_type = "S", range_key = "SK" }
    }
  }

  expect_failures = [var.dynamodb_tables]
}

run "validate_serverless_api_rejects_provisioned_without_capacity" {
  command = plan

  variables {
    dynamodb_tables = {
      items = { hash_key = "PK", hash_type = "S", billing_mode = "PROVISIONED" }
    }
  }

  expect_failures = [var.dynamodb_tables]
}

run "validate_serverless_api_rejects_on_demand_with_capacity" {
  command = plan

  variables {
    dynamodb_tables = {
      items = { hash_key = "PK", hash_type = "S", read_capacity = 5, write_capacity = 5 }
    }
  }

  expect_failures = [var.dynamodb_tables]
}

run "validate_serverless_api_rejects_bad_gsi_projection" {
  command = plan

  variables {
    dynamodb_tables = {
      items = {
        hash_key  = "PK"
        hash_type = "S"
        gsis      = [{ name = "GSI1", hash_key = "GSI1PK", hash_type = "S", projection_type = "EVERYTHING" }]
      }
    }
  }

  expect_failures = [var.dynamodb_tables]
}

run "validate_serverless_api_rejects_rest_without_functions" {
  command = plan

  variables {
    api_type         = "REST"
    lambda_functions = {}
    dynamodb_tables  = {}
  }

  expect_failures = [var.lambda_functions]
}
