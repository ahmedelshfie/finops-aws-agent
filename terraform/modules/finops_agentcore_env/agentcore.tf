data "archive_file" "runtime" {
  type        = "zip"
  source_dir  = var.runtime_source_dir
  output_path = "${path.root}/.terraform-artifacts/${var.environment}-runtime.zip"
}

resource "aws_s3_bucket" "runtime_artifacts" {
  bucket        = "${local.name_prefix}-runtime-${random_id.suffix.hex}"
  force_destroy = var.artifacts_bucket_force_destroy
  tags          = local.tags

  #checkov:skip=CKV_AWS_18:Access logging not required for internal runtime artifact buckets.
  #checkov:skip=CKV_AWS_144:Cross-region replication not required for internal runtime artifact buckets.
}

resource "aws_s3_bucket_ownership_controls" "runtime_artifacts" {
  bucket = aws_s3_bucket.runtime_artifacts.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "runtime_artifacts" {
  bucket = aws_s3_bucket.runtime_artifacts.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "runtime_artifacts" {
  bucket = aws_s3_bucket.runtime_artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.this.arn
      sse_algorithm     = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "runtime_artifacts" {
  bucket                  = aws_s3_bucket.runtime_artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  depends_on = [aws_s3_bucket_ownership_controls.runtime_artifacts]
}

resource "aws_s3_bucket_lifecycle_configuration" "runtime_artifacts" {
  bucket = aws_s3_bucket.runtime_artifacts.id

  rule {
    id     = "expire-noncurrent-runtime-objects"
    status = "Enabled"

    noncurrent_version_expiration {
      noncurrent_days = var.runtime_noncurrent_version_expiration_days
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

resource "aws_s3_bucket_notification" "runtime_artifacts" {
  bucket      = aws_s3_bucket.runtime_artifacts.id
  eventbridge = true
}

resource "aws_s3_object" "runtime" {
  bucket       = aws_s3_bucket.runtime_artifacts.id
  key          = "runtime/${var.environment}/agent-runtime.zip"
  source       = data.archive_file.runtime.output_path
  etag         = filemd5(data.archive_file.runtime.output_path)
  kms_key_id   = aws_kms_key.this.arn
  content_type = "application/zip"

  depends_on = [aws_s3_bucket_server_side_encryption_configuration.runtime_artifacts]
}

resource "aws_iam_role" "gateway" {
  name = "${local.name_prefix}-gateway-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "bedrock-agentcore.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })

  tags = local.tags
}

resource "aws_iam_role_policy" "gateway" {
  name = "${local.name_prefix}-gateway-policy"
  role = aws_iam_role.gateway.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = ["lambda:InvokeFunction"],
        Resource = [
          aws_lambda_function.billing_mcp.arn,
          aws_lambda_function.pricing_mcp.arn,
          aws_lambda_function.knowledge_base_mcp.arn,
          aws_lambda_function.workflow_mcp.arn
        ]
      },
      {
        Effect = "Allow",
        Action = [
          "bedrock-agentcore:AuthorizeAction",
          "bedrock-agentcore:PartiallyAuthorizeActions",
          "bedrock-agentcore:GetPolicyEngine"
        ],
        Resource = "*"
      }
    ]
  })
}

resource "aws_bedrockagentcore_gateway" "this" {
  name            = "${local.name_prefix}-gateway"
  description     = "FinOps MCP gateway for ${local.name_prefix}"
  role_arn        = aws_iam_role.gateway.arn
  authorizer_type = "CUSTOM_JWT"
  protocol_type   = "MCP"
  kms_key_arn     = aws_kms_key.this.arn
  exception_level = "DEBUG"

  authorizer_configuration {
    custom_jwt_authorizer {
      discovery_url    = local.gateway_discovery_url
      allowed_clients  = [aws_cognito_user_pool_client.gateway_m2m.id]
      allowed_audience = [aws_cognito_user_pool_client.gateway_m2m.id]
      allowed_scopes   = local.gateway_scopes
    }
  }

  protocol_configuration {
    mcp {
      instructions       = "Expose FinOps tools for budgets, cost explorer, and optimization insights."
      search_type        = "SEMANTIC"
      supported_versions = ["2025-03-26"]
    }
  }

  tags = local.tags

  lifecycle {

  }
}

resource "aws_bedrockagentcore_gateway_target" "billing" {
  name               = "${local.name_prefix}-billing-target"
  gateway_identifier = aws_bedrockagentcore_gateway.this.gateway_id
  description        = "Billing MCP Lambda target"

  credential_provider_configuration {
    gateway_iam_role {}
  }

  target_configuration {
    mcp {
      lambda {
        lambda_arn = aws_lambda_function.billing_mcp.arn

        tool_schema {
          inline_payload {
            name        = "billing_insights"
            description = "Get budget status, spend trends, and billing summary."

            input_schema {
              type        = "object"
              description = "Request parameters for billing insights."

              property {
                name        = "days"
                type        = "integer"
                description = "Lookback window in days."
                required    = false
              }
            }

            output_schema {
              type = "object"

              property {
                name     = "status"
                type     = "string"
                required = true
              }

              property {
                name = "summary"
                type = "string"
              }
            }
          }
        }
      }
    }
  }
}

resource "aws_bedrockagentcore_gateway_target" "pricing" {
  name               = "${local.name_prefix}-pricing-target"
  gateway_identifier = aws_bedrockagentcore_gateway.this.gateway_id
  description        = "Pricing and optimization MCP Lambda target"

  credential_provider_configuration {
    gateway_iam_role {}
  }

  target_configuration {
    mcp {
      lambda {
        lambda_arn = aws_lambda_function.pricing_mcp.arn

        tool_schema {
          inline_payload {
            name        = "pricing_optimization"
            description = "Get pricing signals and Compute Optimizer recommendations."

            input_schema {
              type        = "object"
              description = "Request parameters for pricing optimization insights."

              property {
                name        = "lookback_days"
                type        = "integer"
                description = "Lookback window in days."
                required    = false
              }
            }

            output_schema {
              type = "object"

              property {
                name     = "status"
                type     = "string"
                required = true
              }

              property {
                name = "summary"
                type = "string"
              }
            }
          }
        }
      }
    }
  }
}

resource "aws_bedrockagentcore_gateway_target" "knowledge_base" {
  name               = "${local.name_prefix}-knowledge-base-target"
  gateway_identifier = aws_bedrockagentcore_gateway.this.gateway_id
  description        = "Knowledge base indexing and retrieval target"

  credential_provider_configuration {
    gateway_iam_role {}
  }

  target_configuration {
    mcp {
      lambda {
        lambda_arn = aws_lambda_function.knowledge_base_mcp.arn

        tool_schema {
          inline_payload {
            name        = "knowledge_base_ops"
            description = "Trigger knowledge base ingestion or semantic retrieval with metadata filters."

            input_schema {
              type        = "object"
              description = "Request parameters for knowledge base operations."

              property {
                name        = "action"
                type        = "string"
                description = "Operation type: search or ingest."
                required    = false
              }

              property {
                name        = "query"
                type        = "string"
                description = "Query string for semantic retrieval."
                required    = false
              }
            }

            output_schema {
              type = "object"

              property {
                name     = "status"
                type     = "string"
                required = true
              }

              property {
                name = "operation"
                type = "string"
              }
            }
          }
        }
      }
    }
  }
}

resource "aws_bedrockagentcore_gateway_target" "workflow" {
  name               = "${local.name_prefix}-workflow-target"
  gateway_identifier = aws_bedrockagentcore_gateway.this.gateway_id
  description        = "Advanced workflow orchestration target"

  credential_provider_configuration {
    gateway_iam_role {}
  }

  target_configuration {
    mcp {
      lambda {
        lambda_arn = aws_lambda_function.workflow_mcp.arn

        tool_schema {
          inline_payload {
            name        = "workflow_report"
            description = "Compile a workflow report from billing, pricing, and knowledge retrieval."

            input_schema {
              type        = "object"
              description = "Workflow inputs."

              property {
                name        = "lookback_days"
                type        = "integer"
                description = "Lookback window for cost analysis."
                required    = false
              }

              property {
                name        = "search_query"
                type        = "string"
                description = "Optional retrieval query for KB lookups."
                required    = false
              }
            }

            output_schema {
              type = "object"

              property {
                name     = "status"
                type     = "string"
                required = true
              }

              property {
                name = "summary"
                type = "string"
              }
            }
          }
        }
      }
    }
  }
}

resource "aws_bedrockagentcore_workload_identity" "this" {
  name = "${local.name_prefix}-workload-identity"

  allowed_resource_oauth2_return_urls = [
    "https://${local.app_branch_fqdn}/oauth/callback",
    "https://${local.app_branch_fqdn}/callback"
  ]
}

resource "aws_bedrockagentcore_oauth2_credential_provider" "cognito" {
  name                       = "${local.name_prefix}-cognito-provider"
  credential_provider_vendor = "CustomOauth2"

  oauth2_provider_config {
    custom_oauth2_provider_config {
      client_id     = aws_cognito_user_pool_client.gateway_m2m.id
      client_secret = aws_cognito_user_pool_client.gateway_m2m.client_secret

      oauth_discovery {
        authorization_server_metadata {
          issuer                 = "https://cognito-idp.${var.region}.amazonaws.com/${aws_cognito_user_pool.this.id}"
          authorization_endpoint = "https://${aws_cognito_user_pool_domain.this.domain}.auth.${var.region}.amazoncognito.com/oauth2/authorize"
          token_endpoint         = "https://${aws_cognito_user_pool_domain.this.domain}.auth.${var.region}.amazoncognito.com/oauth2/token"
          response_types         = ["code", "token"]
        }
      }
    }
  }

  tags = local.tags

  lifecycle {

  }
}

resource "aws_bedrockagentcore_memory" "this" {
  name                  = replace("${local.name_prefix}_memory", "-", "_")
  description           = "Conversation memory for ${local.name_prefix}"
  event_expiry_duration = var.memory_event_expiry_days
  encryption_key_arn    = aws_kms_key.this.arn
  tags                  = local.tags

  lifecycle {

  }
}

resource "aws_iam_role" "runtime" {
  name = "${local.name_prefix}-runtime-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "bedrock-agentcore.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })

  tags = local.tags
}

resource "aws_iam_role_policy" "runtime" {
  name = "${local.name_prefix}-runtime-policy"
  role = aws_iam_role.runtime.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "bedrock:Converse",
          "bedrock:ConverseStream",
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream"
        ],
        Resource = [
          "arn:${data.aws_partition.current.partition}:bedrock:${var.region}::foundation-model/*",
          "arn:${data.aws_partition.current.partition}:bedrock:${var.region}:${data.aws_caller_identity.current.account_id}:inference-profile/*"
        ]
      },
      {
        Effect = "Allow",
        Action = ["secretsmanager:GetSecretValue"],
        Resource = aws_secretsmanager_secret.gateway_client.arn
      },
      {
        Effect = "Allow",
        Action = ["s3:GetObject"],
        Resource = "${aws_s3_bucket.runtime_artifacts.arn}/*"
      },
      {
        Effect = "Allow",
        Action = ["kms:Decrypt"],
        Resource = aws_kms_key.this.arn
      },
      {
        Effect = "Allow",
        Action = [
          "bedrock-agentcore:InvokeGateway",
          "bedrock-agentcore:InvokeAgentRuntime",
          "bedrock-agentcore:CreateEvent",
          "bedrock-agentcore:GetMemoryRecord",
          "bedrock-agentcore:RetrieveMemoryRecords"
        ],
        Resource = "*"
      }
    ]
  })
}

resource "aws_bedrockagentcore_agent_runtime" "this" {
  agent_runtime_name = local.runtime_name_safe
  description        = "FinOps AgentCore runtime for ${local.name_prefix}"
  role_arn           = aws_iam_role.runtime.arn

  agent_runtime_artifact {
    code_configuration {
      entry_point = ["main.py"]
      runtime     = "PYTHON_3_12"

      code {
        s3 {
          bucket = aws_s3_bucket.runtime_artifacts.id
          prefix = aws_s3_object.runtime.key
        }
      }
    }
  }

  environment_variables = {
    AWS_REGION         = var.region
    BEDROCK_MODEL_ID   = var.bedrock_model_id
    GATEWAY_URL        = aws_bedrockagentcore_gateway.this.gateway_url
    GATEWAY_SECRET_ARN = aws_secretsmanager_secret.gateway_client.arn
    AGENT_MEMORY_ARN   = aws_bedrockagentcore_memory.this.arn
    SYSTEM_PROMPT      = "You are a production FinOps assistant. Provide concise cost, budget, and optimization guidance."
    ENVIRONMENT        = var.environment
  }

  authorizer_configuration {
    custom_jwt_authorizer {
      discovery_url    = local.gateway_discovery_url
      allowed_clients  = [aws_cognito_user_pool_client.web.id]
      allowed_audience = [aws_cognito_user_pool_client.web.id]
      allowed_scopes   = local.gateway_scopes
    }
  }

  lifecycle_configuration {
    idle_runtime_session_timeout = 900
    max_lifetime                 = 3600
  }

  network_configuration {
    network_mode = "PUBLIC"
  }

  protocol_configuration {
    server_protocol = "HTTP"
  }

  request_header_configuration {
    request_header_allowlist = ["authorization", "x-correlation-id"]
  }

  tags = local.tags

  lifecycle {
    create_before_destroy = true

  }
}

resource "aws_bedrockagentcore_agent_runtime_endpoint" "this" {
  name             = "${local.name_prefix}-endpoint"
  description      = "Public endpoint for ${local.name_prefix} runtime"
  agent_runtime_id = aws_bedrockagentcore_agent_runtime.this.agent_runtime_id
  tags             = local.tags

  lifecycle {

  }
}
