variable "name" {
  description = "Name prefix applied to all resources."
  type        = string

  validation {
    condition     = length(trimspace(var.name)) > 0 && length(var.name) <= 40
    error_message = "name must be a non-empty string of at most 40 characters (resource names embed it)."
  }
}

# ── API Gateway ───────────────────────────────────────────────────────────────

variable "api_type" {
  description = "REST or HTTP API Gateway. Valid values: REST | HTTP."
  type        = string
  default     = "HTTP"

  validation {
    condition     = contains(["REST", "HTTP"], var.api_type)
    error_message = "api_type must be REST or HTTP."
  }
}

variable "api_stage_name" {
  description = "Stage name for the API Gateway deployment."
  type        = string
  default     = "v1"

  validation {
    condition     = length(trimspace(var.api_stage_name)) > 0
    error_message = "api_stage_name must not be empty."
  }
}

variable "cors_allow_origins" {
  description = "CORS allowed origins (HTTP API only)."
  type        = list(string)
  default     = ["*"]

  validation {
    condition     = alltrue([for o in var.cors_allow_origins : length(trimspace(o)) > 0])
    error_message = "cors_allow_origins must not contain empty strings."
  }
}

# ── Lambda ────────────────────────────────────────────────────────────────────

variable "lambda_functions" {
  description = <<-EOT
    Map of Lambda functions to create. Each key becomes the function name suffix.
    Attributes:
      handler      - module.function reference (e.g. "index.handler")
      runtime      - Lambda runtime (e.g. "python3.12")
      source_dir   - path to the directory containing source code (zipped automatically)
      memory_mb    - allocated memory in MB (default 128)
      timeout_sec  - function timeout in seconds (default 30)
      environment  - map of environment variables
      http_route   - HTTP API route expression, e.g. "GET /items" (optional)
  EOT
  type = map(object({
    handler     = string
    runtime     = string
    source_dir  = string
    memory_mb   = optional(number, 128)
    timeout_sec = optional(number, 30)
    environment = optional(map(string), {})
    http_route  = optional(string, null)
  }))

  validation {
    condition     = var.api_type == "REST" ? length(var.lambda_functions) > 0 : true
    error_message = "lambda_functions must contain at least one function when api_type is REST (the first function, by sorted key, becomes the proxy integration)."
  }

  validation {
    condition = alltrue([
      for fn in var.lambda_functions :
      fn.memory_mb >= 128 && fn.memory_mb <= 10240
    ])
    error_message = "Lambda memory_mb must be between 128 and 10240."
  }

  validation {
    condition = alltrue([
      for fn in var.lambda_functions :
      fn.timeout_sec >= 1 && fn.timeout_sec <= 900
    ])
    error_message = "Lambda timeout_sec must be between 1 and 900."
  }

  validation {
    condition = alltrue([
      for fn in var.lambda_functions :
      length(trimspace(fn.handler)) > 0 &&
      length(trimspace(fn.runtime)) > 0 &&
      length(trimspace(fn.source_dir)) > 0
    ])
    error_message = "handler, runtime, and source_dir must be non-empty for each Lambda function."
  }
}

variable "lambda_vpc_config" {
  description = "Place Lambdas inside a VPC. Leave null to run outside a VPC."
  type = object({
    subnet_ids         = list(string)
    security_group_ids = list(string)
  })
  default = null
}

# ── DynamoDB ──────────────────────────────────────────────────────────────────

variable "dynamodb_tables" {
  description = <<-EOT
    Map of DynamoDB tables to create.
    Attributes:
      hash_key     - partition key name
      hash_type    - S | N | B
      range_key    - sort key name (optional)
      range_type   - S | N | B (required when range_key is set)
      billing_mode - PAY_PER_REQUEST | PROVISIONED (default PAY_PER_REQUEST)
      read_capacity  - required when billing_mode = PROVISIONED
      write_capacity - required when billing_mode = PROVISIONED
      ttl_attribute  - attribute name used for TTL (optional)
      gsis           - list of GSI definitions (optional)
  EOT
  type = map(object({
    hash_key       = string
    hash_type      = string
    range_key      = optional(string, null)
    range_type     = optional(string, null)
    billing_mode   = optional(string, "PAY_PER_REQUEST")
    read_capacity  = optional(number, null)
    write_capacity = optional(number, null)
    ttl_attribute  = optional(string, null)
    gsis = optional(list(object({
      name            = string
      hash_key        = string
      hash_type       = string
      range_key       = optional(string, null)
      range_type      = optional(string, null)
      projection_type = optional(string, "ALL")
      read_capacity   = optional(number, null)
      write_capacity  = optional(number, null)
    })), [])
  }))
  default = {}

  validation {
    condition = alltrue([
      for t in var.dynamodb_tables :
      contains(["S", "N", "B"], t.hash_type) &&
      (t.range_type == null || contains(["S", "N", "B"], t.range_type))
    ])
    error_message = "hash_type and range_type must be one of S, N, or B."
  }

  validation {
    condition = alltrue([
      for t in var.dynamodb_tables :
      (t.range_key == null) == (t.range_type == null)
    ])
    error_message = "range_type is required exactly when range_key is set."
  }

  validation {
    condition = alltrue([
      for t in var.dynamodb_tables :
      contains(["PAY_PER_REQUEST", "PROVISIONED"], t.billing_mode)
    ])
    error_message = "billing_mode must be PAY_PER_REQUEST or PROVISIONED."
  }

  validation {
    condition = alltrue([
      for t in var.dynamodb_tables :
      t.billing_mode == "PROVISIONED" ? (
        t.read_capacity != null && t.read_capacity >= 1 &&
        t.write_capacity != null && t.write_capacity >= 1
      ) : true
    ])
    error_message = "read_capacity and write_capacity (both >= 1) are required when billing_mode is PROVISIONED."
  }

  validation {
    condition = alltrue([
      for t in var.dynamodb_tables :
      t.billing_mode == "PAY_PER_REQUEST" ? (t.read_capacity == null && t.write_capacity == null) : true
    ])
    error_message = "read_capacity and write_capacity must be null when billing_mode is PAY_PER_REQUEST."
  }

  validation {
    condition = alltrue(flatten([
      for t in var.dynamodb_tables : [
        for gsi in t.gsis :
        length(trimspace(gsi.name)) > 0 &&
        contains(["ALL", "INCLUDE", "KEYS_ONLY"], gsi.projection_type) &&
        (gsi.range_key == null) == (gsi.range_type == null)
      ]
    ]))
    error_message = "Each GSI needs a non-empty name, a projection_type of ALL, INCLUDE, or KEYS_ONLY, and range_type exactly when range_key is set."
  }
}

variable "tags" {
  description = "Additional tags merged onto every resource."
  type        = map(string)
  default     = {}
}
