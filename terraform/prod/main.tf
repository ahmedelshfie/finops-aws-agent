locals {
  environment = "prod"
}

module "prod" {
  source = "../modules/finops_agentcore_env"

  project_name                     = var.project_name
  environment                      = local.environment
  region                           = var.aws_region
  bedrock_model_id                 = var.bedrock_model_id
  runtime_source_dir               = "${path.module}/app/runtime"
  billing_lambda_source_dir        = "${path.module}/app/mcp/billing"
  pricing_lambda_source_dir        = "${path.module}/app/mcp/pricing"
  knowledge_base_lambda_source_dir = "${path.module}/app/mcp/knowledge_base"
  workflow_lambda_source_dir       = "${path.module}/app/mcp/workflow"
  knowledge_base_id                = var.knowledge_base_id
  knowledge_base_data_source_id    = var.knowledge_base_data_source_id
  monthly_budget_limit_usd         = var.monthly_budget_limit_usd
  budget_time_period_start         = var.budget_time_period_start
  cloudtrail_log_retention_days    = var.cloudtrail_log_retention_days
  lambda_log_retention_days        = var.lambda_log_retention_days
  lambda_reserved_concurrency      = var.lambda_reserved_concurrency
  runtime_noncurrent_version_expiration_days = var.runtime_noncurrent_version_expiration_days
  artifacts_bucket_force_destroy   = var.artifacts_bucket_force_destroy
  enable_termination_protection    = var.enable_termination_protection
  alarm_notification_emails        = var.alarm_notification_emails
  cognito_domain_prefix            = var.cognito_domain_prefix
  cognito_callback_urls            = var.cognito_callback_urls
  cognito_logout_urls              = var.cognito_logout_urls
  cognito_web_scopes               = var.cognito_web_scopes
  amplify_repository_url           = var.amplify_repository_url
  amplify_oauth_token              = var.amplify_oauth_token
  tags                             = var.tags
}
