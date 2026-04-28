data "archive_file" "billing_mcp" {
  type        = "zip"
  source_dir  = var.billing_lambda_source_dir
  output_path = "${path.root}/.terraform-artifacts/${var.environment}-billing-mcp.zip"
}

data "archive_file" "pricing_mcp" {
  type        = "zip"
  source_dir  = var.pricing_lambda_source_dir
  output_path = "${path.root}/.terraform-artifacts/${var.environment}-pricing-mcp.zip"
}

data "archive_file" "knowledge_base_mcp" {
  type        = "zip"
  source_dir  = var.knowledge_base_lambda_source_dir
  output_path = "${path.root}/.terraform-artifacts/${var.environment}-knowledge-base-mcp.zip"
}

data "archive_file" "workflow_mcp" {
  type        = "zip"
  source_dir  = var.workflow_lambda_source_dir
  output_path = "${path.root}/.terraform-artifacts/${var.environment}-workflow-mcp.zip"
}

resource "aws_iam_role" "lambda" {
  name = "${local.name_prefix}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "lambda.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })

  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_xray" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AWSXRayDaemonWriteAccess"
}

resource "aws_iam_role_policy" "lambda_finops" {
  name = "${local.name_prefix}-lambda-finops"
  role = aws_iam_role.lambda.id

  #checkov:skip=CKV_AWS_355:Cost Explorer and Compute Optimizer require * resource.
  #checkov:skip=CKV_AWS_290:Internal read/write access required for finops tools.

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "ce:GetCostAndUsage",
          "ce:GetDimensionValues",
          "ce:GetCostForecast",
          "ce:GetAnomalies",
          "budgets:ViewBudget",
          "budgets:DescribeBudget",
          "budgets:DescribeBudgets",
          "compute-optimizer:GetEnrollmentStatus",
          "compute-optimizer:GetEC2InstanceRecommendations",
          "compute-optimizer:GetLambdaFunctionRecommendations",
          "compute-optimizer:GetEBSVolumeRecommendations",
          "compute-optimizer:GetAutoScalingGroupRecommendations",
          "bedrock:Retrieve",
          "bedrock:StartIngestionJob"
        ],
        Resource = "*"
      },
      {
        Effect = "Allow",
        Action = ["lambda:InvokeFunction"],
        Resource = [
          aws_lambda_function.billing_mcp.arn,
          aws_lambda_function.pricing_mcp.arn,
          aws_lambda_function.knowledge_base_mcp.arn
        ]
      },
      {
        Effect = "Allow",
        Action = ["kms:Decrypt", "kms:Encrypt", "kms:GenerateDataKey"],
        Resource = aws_kms_key.this.arn
      }
    ]
  })
}

resource "aws_cloudwatch_log_group" "billing_mcp" {
  name              = "/aws/lambda/${local.name_prefix}-billing-mcp"
  retention_in_days = var.lambda_log_retention_days
  kms_key_id        = aws_kms_key.this.arn
  tags              = local.tags
}

resource "aws_cloudwatch_log_group" "pricing_mcp" {
  name              = "/aws/lambda/${local.name_prefix}-pricing-mcp"
  retention_in_days = var.lambda_log_retention_days
  kms_key_id        = aws_kms_key.this.arn
  tags              = local.tags
}

resource "aws_cloudwatch_log_group" "knowledge_base_mcp" {
  name              = "/aws/lambda/${local.name_prefix}-knowledge-base-mcp"
  retention_in_days = var.lambda_log_retention_days
  kms_key_id        = aws_kms_key.this.arn
  tags              = local.tags
}

resource "aws_cloudwatch_log_group" "workflow_mcp" {
  name              = "/aws/lambda/${local.name_prefix}-workflow-mcp"
  retention_in_days = var.lambda_log_retention_days
  kms_key_id        = aws_kms_key.this.arn
  tags              = local.tags
}

resource "aws_lambda_function" "billing_mcp" {
  function_name    = "${local.name_prefix}-billing-mcp"
  role             = aws_iam_role.lambda.arn

  #checkov:skip=CKV_AWS_116:DLQ is not required for synchronous MCP invocations.
  #checkov:skip=CKV_AWS_117:MCP Lambdas do not require VPC access.
  #checkov:skip=CKV_AWS_272:Code signing is not required for internal MCP tools.
  handler          = "app.lambda_handler"
  runtime          = "python3.12"
  timeout          = 30
  memory_size      = 256
  filename         = data.archive_file.billing_mcp.output_path
  source_code_hash = data.archive_file.billing_mcp.output_base64sha256
  kms_key_arn      = aws_kms_key.this.arn

  tracing_config {
    mode = "Active"
  }

  reserved_concurrent_executions = var.lambda_reserved_concurrency

  environment {
    variables = {
      DEFAULT_BUDGET_NAME = aws_budgets_budget.monthly.name
      AWS_REGION          = var.region
      LOG_LEVEL           = "INFO"
    }
  }

  tags = local.tags

  depends_on = [aws_cloudwatch_log_group.billing_mcp]
}

resource "aws_lambda_function" "pricing_mcp" {
  function_name    = "${local.name_prefix}-pricing-mcp"
  role             = aws_iam_role.lambda.arn

  #checkov:skip=CKV_AWS_116:DLQ is not required for synchronous MCP invocations.
  #checkov:skip=CKV_AWS_117:MCP Lambdas do not require VPC access.
  #checkov:skip=CKV_AWS_272:Code signing is not required for internal MCP tools.
  handler          = "app.lambda_handler"
  runtime          = "python3.12"
  timeout          = 30
  memory_size      = 256
  filename         = data.archive_file.pricing_mcp.output_path
  source_code_hash = data.archive_file.pricing_mcp.output_base64sha256
  kms_key_arn      = aws_kms_key.this.arn

  tracing_config {
    mode = "Active"
  }

  reserved_concurrent_executions = var.lambda_reserved_concurrency

  environment {
    variables = {
      AWS_REGION = var.region
      LOG_LEVEL  = "INFO"
    }
  }

  tags = local.tags

  depends_on = [aws_cloudwatch_log_group.pricing_mcp]
}

resource "aws_lambda_function" "knowledge_base_mcp" {
  function_name    = "${local.name_prefix}-knowledge-base-mcp"
  role             = aws_iam_role.lambda.arn

  #checkov:skip=CKV_AWS_116:DLQ is not required for synchronous MCP invocations.
  #checkov:skip=CKV_AWS_117:MCP Lambdas do not require VPC access.
  #checkov:skip=CKV_AWS_272:Code signing is not required for internal MCP tools.
  handler          = "app.lambda_handler"
  runtime          = "python3.12"
  timeout          = 30
  memory_size      = 256
  filename         = data.archive_file.knowledge_base_mcp.output_path
  source_code_hash = data.archive_file.knowledge_base_mcp.output_base64sha256
  kms_key_arn      = aws_kms_key.this.arn

  tracing_config {
    mode = "Active"
  }

  reserved_concurrent_executions = var.lambda_reserved_concurrency

  environment {
    variables = {
      AWS_REGION                    = var.region
      LOG_LEVEL                     = "INFO"
      KNOWLEDGE_BASE_ID             = var.knowledge_base_id != null ? var.knowledge_base_id : ""
      KNOWLEDGE_BASE_DATA_SOURCE_ID = var.knowledge_base_data_source_id != null ? var.knowledge_base_data_source_id : ""
    }
  }

  tags = local.tags

  depends_on = [aws_cloudwatch_log_group.knowledge_base_mcp]
}

resource "aws_lambda_function" "workflow_mcp" {
  function_name    = "${local.name_prefix}-workflow-mcp"
  role             = aws_iam_role.lambda.arn

  #checkov:skip=CKV_AWS_116:DLQ is not required for synchronous MCP invocations.
  #checkov:skip=CKV_AWS_117:MCP Lambdas do not require VPC access.
  #checkov:skip=CKV_AWS_272:Code signing is not required for internal MCP tools.
  handler          = "app.lambda_handler"
  runtime          = "python3.12"
  timeout          = 30
  memory_size      = 512
  filename         = data.archive_file.workflow_mcp.output_path
  source_code_hash = data.archive_file.workflow_mcp.output_base64sha256
  kms_key_arn      = aws_kms_key.this.arn

  tracing_config {
    mode = "Active"
  }

  reserved_concurrent_executions = var.lambda_reserved_concurrency

  environment {
    variables = {
      AWS_REGION                   = var.region
      LOG_LEVEL                    = "INFO"
      BILLING_FUNCTION_NAME        = aws_lambda_function.billing_mcp.function_name
      PRICING_FUNCTION_NAME        = aws_lambda_function.pricing_mcp.function_name
      KNOWLEDGE_BASE_FUNCTION_NAME = aws_lambda_function.knowledge_base_mcp.function_name
    }
  }

  tags = local.tags

  depends_on = [aws_cloudwatch_log_group.workflow_mcp]
}

resource "aws_budgets_budget" "monthly" {
  name              = "${local.name_prefix}-monthly-budget"
  budget_type       = "COST"
  limit_amount      = tostring(var.monthly_budget_limit_usd)
  limit_unit        = "USD"
  time_unit         = "MONTHLY"
  time_period_start = var.budget_time_period_start

  cost_types {
    include_credit             = false
    include_discount           = true
    include_other_subscription = true
    include_recurring          = true
    include_refund             = false
    include_subscription       = true
    include_support            = true
    include_tax                = true
    include_upfront            = true
    use_amortized              = false
    use_blended                = false
  }
}

resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  for_each = {
    billing        = aws_lambda_function.billing_mcp.function_name
    pricing        = aws_lambda_function.pricing_mcp.function_name
    knowledge_base = aws_lambda_function.knowledge_base_mcp.function_name
    workflow       = aws_lambda_function.workflow_mcp.function_name
  }

  alarm_name          = "${local.name_prefix}-${each.key}-errors"
  namespace           = "AWS/Lambda"
  metric_name         = "Errors"
  dimensions          = { FunctionName = each.value }
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_description   = "Lambda error alarm for ${each.value}"
  alarm_actions       = try([aws_sns_topic.alerts[0].arn], [])
  ok_actions          = try([aws_sns_topic.alerts[0].arn], [])
  tags                = local.tags
}
