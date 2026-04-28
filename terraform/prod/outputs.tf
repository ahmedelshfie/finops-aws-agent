output "app_branch_fqdn" {
  description = "Amplify branch FQDN for the production environment."
  value       = module.prod.app_branch_fqdn
}

output "gateway_url" {
  description = "AgentCore Gateway URL in production."
  value       = module.prod.gateway_url
}

output "runtime_endpoint_arn" {
  description = "ARN of the production AgentCore runtime endpoint."
  value       = module.prod.runtime_endpoint_arn
}

output "cognito_user_pool_id" {
  description = "Cognito user pool ID for production users."
  value       = module.prod.cognito_user_pool_id
}

output "cognito_identity_pool_id" {
  description = "Cognito identity pool ID used by the production frontend."
  value       = module.prod.cognito_identity_pool_id
}

output "monthly_budget_name" {
  description = "Name of the production AWS Budget resource."
  value       = module.prod.monthly_budget_name
}

output "alarm_topic_arn" {
  description = "SNS topic ARN used for production alarms, if configured."
  value       = module.prod.alarm_topic_arn
}
