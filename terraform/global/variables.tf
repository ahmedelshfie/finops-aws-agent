variable "aws_region" {
  description = "AWS region for global resources such as Route53 records."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.aws_region))
    error_message = "aws_region must be a valid AWS region identifier, for example us-east-1."
  }
}

variable "hosted_zone_name" {
  description = "Public hosted zone name (for example example.com)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9.-]+\\.?$", var.hosted_zone_name))
    error_message = "hosted_zone_name must be a valid DNS zone name."
  }
}

variable "record_name" {
  description = "Subdomain prefix used for failover endpoint."
  type        = string
  default     = "finops"

  validation {
    condition     = can(regex("^[a-z0-9-]{1,63}$", var.record_name))
    error_message = "record_name must contain lowercase letters, numbers, or hyphens."
  }
}

variable "prod_state_bucket" {
  description = "S3 bucket holding prod Terraform state."
  type        = string
}

variable "prod_state_key" {
  description = "S3 key for prod Terraform state object."
  type        = string
}

variable "prod_state_region" {
  description = "AWS region where prod state bucket exists."
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.prod_state_region))
    error_message = "prod_state_region must be a valid AWS region identifier."
  }
}

variable "dr_state_bucket" {
  description = "S3 bucket holding DR Terraform state."
  type        = string
}

variable "dr_state_key" {
  description = "S3 key for DR Terraform state object."
  type        = string
}

variable "dr_state_region" {
  description = "AWS region where DR state bucket exists."
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.dr_state_region))
    error_message = "dr_state_region must be a valid AWS region identifier."
  }
}

variable "health_check_path" {
  description = "HTTPS path used by Route53 health checks against the primary endpoint."
  type        = string
  default     = "/"

  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "health_check_path must start with '/'."
  }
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
