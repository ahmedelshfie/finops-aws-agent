variable "project_name" {
  description = "Project name used for naming and tagging."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]{3,40}$", var.project_name))
    error_message = "project_name must be 3-40 characters and only contain letters, numbers, and hyphens."
  }
}

variable "environment" {
  description = "Environment name, for example prod or dr."
  type        = string

  validation {
    condition     = contains(["prod", "dr"], var.environment)
    error_message = "environment must be either prod or dr."
  }
}

variable "region" {
  description = "AWS region for this environment."
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.region))
    error_message = "region must be a valid AWS region identifier, for example us-east-1."
  }
}

variable "bedrock_model_id" {
  description = "Amazon Bedrock model ID enabled in the target account and region."
  type        = string

  validation {
    condition     = length(trimspace(var.bedrock_model_id)) > 0
    error_message = "bedrock_model_id cannot be empty."
  }
}

variable "runtime_source_dir" {
  description = "Local path to the AgentCore runtime source directory."
  type        = string
}

variable "billing_lambda_source_dir" {
  description = "Local path to the billing MCP Lambda source directory."
  type        = string
}

variable "pricing_lambda_source_dir" {
  description = "Local path to the pricing MCP Lambda source directory."
  type        = string
}

variable "knowledge_base_lambda_source_dir" {
  description = "Local path to the knowledge base MCP Lambda source directory."
  type        = string
}

variable "workflow_lambda_source_dir" {
  description = "Local path to the workflow MCP Lambda source directory."
  type        = string
}

variable "knowledge_base_id" {
  description = "Bedrock Knowledge Base ID used by knowledge base MCP handlers."
  type        = string
  default     = null
}

variable "knowledge_base_data_source_id" {
  description = "Bedrock Knowledge Base data source ID used for ingestion jobs."
  type        = string
  default     = null

  validation {
    condition = (
      (var.knowledge_base_id == null && var.knowledge_base_data_source_id == null) ||
      (var.knowledge_base_id != null && var.knowledge_base_data_source_id != null)
    )
    error_message = "knowledge_base_id and knowledge_base_data_source_id must either both be set or both be null."
  }
}

variable "monthly_budget_limit_usd" {
  description = "Monthly budget amount in USD."
  type        = number
  default     = 1000

  validation {
    condition     = var.monthly_budget_limit_usd > 0
    error_message = "monthly_budget_limit_usd must be greater than 0."
  }
}

variable "budget_time_period_start" {
  description = "Optional budget start timestamp in AWS Budget format YYYY-MM-DD_00:00. Null lets AWS use service defaults."
  type        = string
  default     = null

  validation {
    condition     = var.budget_time_period_start == null || can(regex("^[0-9]{4}-[0-9]{2}-[0-9]{2}_00:00$", var.budget_time_period_start))
    error_message = "budget_time_period_start must match YYYY-MM-DD_00:00 when set."
  }
}

variable "memory_event_expiry_days" {
  description = "Retention period in days for AgentCore memory events."
  type        = number
  default     = 30

  validation {
    condition     = var.memory_event_expiry_days >= 1 && var.memory_event_expiry_days <= 365
    error_message = "memory_event_expiry_days must be between 1 and 365."
  }
}

variable "cloudtrail_log_retention_days" {
  description = "Retention in days for CloudTrail CloudWatch logs."
  type        = number
  default     = 365

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.cloudtrail_log_retention_days)
    error_message = "cloudtrail_log_retention_days must be a supported CloudWatch Logs retention value."
  }
}

variable "lambda_log_retention_days" {
  description = "Retention in days for MCP Lambda CloudWatch log groups."
  type        = number
  default     = 365

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.lambda_log_retention_days)
    error_message = "lambda_log_retention_days must be a supported CloudWatch Logs retention value."
  }
}

variable "lambda_reserved_concurrency" {
  description = "Reserved concurrent executions for each MCP Lambda. Set -1 to use the unreserved account pool. Set a positive integer (e.g. 100) to cap concurrency in production."
  type        = number
  default     = -1

  validation {
    condition     = var.lambda_reserved_concurrency == -1 || var.lambda_reserved_concurrency >= 1
    error_message = "lambda_reserved_concurrency must be -1 (unreserved) or a positive integer."
  }
}

variable "runtime_noncurrent_version_expiration_days" {
  description = "Days before noncurrent runtime artifact object versions expire. Helps control S3 storage growth."
  type        = number
  default     = 90

  validation {
    condition     = var.runtime_noncurrent_version_expiration_days >= 1
    error_message = "runtime_noncurrent_version_expiration_days must be at least 1 day."
  }
}

variable "artifacts_bucket_force_destroy" {
  description = "Whether runtime artifact and CloudTrail buckets can be force-destroyed. Keep false for production safety."
  type        = bool
  default     = false
}

variable "enable_termination_protection" {
  description = "Enable prevent_destroy lifecycle on critical security and identity resources."
  type        = bool
  default     = true
}

variable "cognito_domain_prefix" {
  description = "Optional custom prefix for the Cognito hosted UI domain. Leave null to auto-generate."
  type        = string
  default     = null

  validation {
    condition     = var.cognito_domain_prefix == null || can(regex("^[a-z0-9-]{1,63}$", var.cognito_domain_prefix))
    error_message = "cognito_domain_prefix must contain lowercase letters, numbers, or hyphens."
  }
}

variable "cognito_callback_urls" {
  description = "Callback URLs for Cognito web clients."
  type        = list(string)

  validation {
    condition     = length(var.cognito_callback_urls) > 0
    error_message = "cognito_callback_urls must contain at least one callback URL."
  }

  validation {
    condition = alltrue([
      for url in var.cognito_callback_urls : can(regex("^https?://", url))
    ])
    error_message = "Each callback URL must start with http:// or https://."
  }
}

variable "cognito_logout_urls" {
  description = "Logout URLs for Cognito web clients."
  type        = list(string)

  validation {
    condition     = length(var.cognito_logout_urls) > 0
    error_message = "cognito_logout_urls must contain at least one logout URL."
  }

  validation {
    condition = alltrue([
      for url in var.cognito_logout_urls : can(regex("^https?://", url))
    ])
    error_message = "Each logout URL must start with http:// or https://."
  }
}

variable "cognito_web_scopes" {
  description = "OAuth scopes for frontend web sign-in."
  type        = list(string)
  default     = ["email", "openid", "profile"]
}

variable "amplify_repository_url" {
  description = "Optional Git repository URL for Amplify."
  type        = string
  default     = null

  validation {
    condition     = var.amplify_repository_url == null || can(regex("^(https://|git@)", var.amplify_repository_url))
    error_message = "amplify_repository_url must be an HTTPS or git SSH URL when set."
  }
}

variable "amplify_oauth_token" {
  description = "Optional OAuth token for a private Amplify repository."
  type        = string
  default     = null
  sensitive   = true
}

variable "alarm_notification_emails" {
  description = "Optional email endpoints for alarm notifications via SNS."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for email in var.alarm_notification_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", email))
    ])
    error_message = "alarm_notification_emails must contain valid email addresses."
  }
}

variable "tags" {
  description = "Additional tags. Must include Owner, CostCenter, and Application for governance."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      contains(keys(var.tags), "Owner"),
      contains(keys(var.tags), "CostCenter"),
      contains(keys(var.tags), "Application")
    ])
    error_message = "tags must include Owner, CostCenter, and Application keys."
  }
}
