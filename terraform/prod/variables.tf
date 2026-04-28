variable "aws_region" {
  description = "Primary production AWS region."
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.aws_region))
    error_message = "aws_region must be a valid AWS region identifier, for example us-east-1."
  }
}

variable "project_name" {
  description = "Project/application name used for naming."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]{3,40}$", var.project_name))
    error_message = "project_name must be 3-40 characters and only contain letters, numbers, and hyphens."
  }
}

variable "bedrock_model_id" {
  description = "Bedrock model identifier for runtime inference."
  type        = string

  validation {
    condition     = length(trimspace(var.bedrock_model_id)) > 0
    error_message = "bedrock_model_id cannot be empty."
  }
}

variable "knowledge_base_id" {
  description = "Optional Bedrock knowledge base identifier."
  type        = string
  default     = null
}

variable "knowledge_base_data_source_id" {
  description = "Optional Bedrock knowledge base data source identifier."
  type        = string
  default     = null
}

variable "monthly_budget_limit_usd" {
  description = "Monthly spend budget in USD."
  type        = number
  default     = 1000

  validation {
    condition     = var.monthly_budget_limit_usd > 0
    error_message = "monthly_budget_limit_usd must be greater than 0."
  }
}

variable "budget_time_period_start" {
  description = "Optional budget start timestamp in format YYYY-MM-DD_00:00."
  type        = string
  default     = null

  validation {
    condition     = var.budget_time_period_start == null || can(regex("^[0-9]{4}-[0-9]{2}-[0-9]{2}_00:00$", var.budget_time_period_start))
    error_message = "budget_time_period_start must match YYYY-MM-DD_00:00 when set."
  }
}

variable "cloudtrail_log_retention_days" {
  description = "CloudTrail log retention in days."
  type        = number
  default     = 365

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.cloudtrail_log_retention_days)
    error_message = "cloudtrail_log_retention_days must be a supported CloudWatch Logs retention value."
  }
}

variable "lambda_log_retention_days" {
  description = "Lambda log retention in days."
  type        = number
  default     = 365

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.lambda_log_retention_days)
    error_message = "lambda_log_retention_days must be a supported CloudWatch Logs retention value."
  }
}

variable "lambda_reserved_concurrency" {
  description = "Reserved concurrent executions for each MCP Lambda. Use -1 for unreserved (account pool). Set a positive integer to cap concurrency in production."
  type        = number
  default     = -1

  validation {
    condition     = var.lambda_reserved_concurrency == -1 || var.lambda_reserved_concurrency >= 1
    error_message = "lambda_reserved_concurrency must be -1 or a positive integer."
  }
}


variable "runtime_noncurrent_version_expiration_days" {
  description = "Days before noncurrent runtime artifact object versions expire in S3."
  type        = number
  default     = 90

  validation {
    condition     = var.runtime_noncurrent_version_expiration_days >= 1
    error_message = "runtime_noncurrent_version_expiration_days must be at least 1 day."
  }
}

variable "artifacts_bucket_force_destroy" {
  description = "Allow artifact/trail S3 buckets to be destroyed with non-empty contents."
  type        = bool
  default     = false
}

variable "enable_termination_protection" {
  description = "Enable prevent_destroy lifecycle for critical resources."
  type        = bool
  default     = true
}

variable "alarm_notification_emails" {
  description = "Optional list of email recipients for alarms."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for email in var.alarm_notification_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", email))
    ])
    error_message = "alarm_notification_emails must contain valid email addresses."
  }
}

variable "cognito_domain_prefix" {
  description = "Optional Cognito hosted UI domain prefix override."
  type        = string
  default     = null

  validation {
    condition     = var.cognito_domain_prefix == null || can(regex("^[a-z0-9-]{1,63}$", var.cognito_domain_prefix))
    error_message = "cognito_domain_prefix must contain lowercase letters, numbers, or hyphens."
  }
}

variable "cognito_callback_urls" {
  description = "OAuth callback URLs for frontend authentication."
  type        = list(string)

  validation {
    condition     = length(var.cognito_callback_urls) > 0
    error_message = "cognito_callback_urls must contain at least one URL."
  }

  validation {
    condition = alltrue([
      for url in var.cognito_callback_urls : can(regex("^https?://", url))
    ])
    error_message = "Each cognito_callback_urls entry must start with http:// or https://."
  }
}

variable "cognito_logout_urls" {
  description = "OAuth logout URLs for frontend authentication."
  type        = list(string)

  validation {
    condition     = length(var.cognito_logout_urls) > 0
    error_message = "cognito_logout_urls must contain at least one URL."
  }

  validation {
    condition = alltrue([
      for url in var.cognito_logout_urls : can(regex("^https?://", url))
    ])
    error_message = "Each cognito_logout_urls entry must start with http:// or https://."
  }
}

variable "cognito_web_scopes" {
  description = "OAuth scopes requested by frontend clients."
  type        = list(string)
  default     = ["email", "openid", "profile"]
}

variable "amplify_repository_url" {
  description = "Optional Amplify repository URL."
  type        = string
  default     = null

  validation {
    condition     = var.amplify_repository_url == null || can(regex("^(https://|git@)", var.amplify_repository_url))
    error_message = "amplify_repository_url must be an HTTPS or git SSH URL when set."
  }
}

variable "amplify_oauth_token" {
  description = "Optional Amplify OAuth token for private repositories."
  type        = string
  default     = null
  sensitive   = true
}

variable "tags" {
  description = "Tags for governance, ownership, and cost allocation. Must include Owner, CostCenter, Application."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      contains(keys(var.tags), "Owner"),
      contains(keys(var.tags), "CostCenter"),
      contains(keys(var.tags), "Application")
    ])
    error_message = "tags must include Owner, CostCenter, and Application."
  }
}
