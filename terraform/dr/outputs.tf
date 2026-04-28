output "app_branch_fqdn" {
  description = "Amplify branch FQDN for the DR environment."
  value       = module.dr.app_branch_fqdn
}

output "gateway_url" {
  description = "AgentCore Gateway URL in DR."
  value       = module.dr.gateway_url
}

output "runtime_endpoint_arn" {
  description = "ARN of the DR AgentCore runtime endpoint."
  value       = module.dr.runtime_endpoint_arn
}

output "cognito_user_pool_id" {
  description = "Cognito user pool ID for DR users."
  value       = module.dr.cognito_user_pool_id
}

output "cognito_identity_pool_id" {
  description = "Cognito identity pool ID used by the DR frontend."
  value       = module.dr.cognito_identity_pool_id
}

output "monthly_budget_name" {
  description = "Name of the DR AWS Budget resource."
  value       = module.dr.monthly_budget_name
}

output "alarm_topic_arn" {
  description = "SNS topic ARN used for DR alarms, if configured."
  value       = module.dr.alarm_topic_arn
}
