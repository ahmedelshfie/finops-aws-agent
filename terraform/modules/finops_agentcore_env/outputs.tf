output "region" {
  description = "AWS region where the environment is deployed."
  value       = var.region
}

output "app_default_domain" {
  description = "Default Amplify app domain."
  value       = aws_amplify_app.this.default_domain
}

output "app_branch_fqdn" {
  description = "Fully qualified domain name for the Amplify main branch."
  value       = local.app_branch_fqdn
}

output "cognito_user_pool_id" {
  description = "Cognito user pool ID."
  value       = aws_cognito_user_pool.this.id
}

output "cognito_web_client_id" {
  description = "Cognito web app client ID."
  value       = aws_cognito_user_pool_client.web.id
}

output "cognito_identity_pool_id" {
  description = "Cognito identity pool ID."
  value       = aws_cognito_identity_pool.this.id
}

output "gateway_id" {
  description = "Bedrock AgentCore gateway identifier."
  value       = aws_bedrockagentcore_gateway.this.gateway_id
}

output "gateway_url" {
  description = "Bedrock AgentCore gateway URL."
  value       = aws_bedrockagentcore_gateway.this.gateway_url
}

output "memory_arn" {
  description = "ARN of the Bedrock AgentCore memory resource."
  value       = aws_bedrockagentcore_memory.this.arn
}

output "runtime_arn" {
  description = "ARN of the Bedrock AgentCore runtime."
  value       = aws_bedrockagentcore_agent_runtime.this.agent_runtime_arn
}

output "runtime_endpoint_arn" {
  description = "ARN of the Bedrock AgentCore runtime endpoint."
  value       = aws_bedrockagentcore_agent_runtime_endpoint.this.agent_runtime_endpoint_arn
}

output "workload_identity_arn" {
  description = "ARN of the Bedrock AgentCore workload identity."
  value       = aws_bedrockagentcore_workload_identity.this.workload_identity_arn
}

output "oauth2_provider_arn" {
  description = "ARN of the OAuth2 credential provider used by AgentCore."
  value       = aws_bedrockagentcore_oauth2_credential_provider.cognito.credential_provider_arn
}

output "cloudtrail_arn" {
  description = "ARN of the CloudTrail trail."
  value       = aws_cloudtrail.this.arn
}

output "kms_key_arn" {
  description = "KMS key ARN used by the environment resources."
  value       = aws_kms_key.this.arn
}

output "monthly_budget_name" {
  description = "Name of the monthly AWS budget."
  value       = aws_budgets_budget.monthly.name
}

output "alarm_topic_arn" {
  description = "SNS topic ARN used for alarms, if configured."
  value       = try(aws_sns_topic.alerts[0].arn, null)
}

output "cognito_hosted_ui_domain" {
  description = "Cognito hosted UI domain URL root."
  value       = "${aws_cognito_user_pool_domain.this.domain}.auth.${var.region}.amazoncognito.com"
}

output "cognito_callback_urls" {
  description = "Configured Cognito callback URLs."
  value       = var.cognito_callback_urls
}

output "cognito_logout_urls" {
  description = "Configured Cognito logout URLs."
  value       = var.cognito_logout_urls
}
