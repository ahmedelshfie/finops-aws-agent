variable "zone_name" {
  description = "Public Route53 hosted zone name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9.-]+\\.?$", var.zone_name))
    error_message = "zone_name must be a valid DNS zone name."
  }
}

variable "record_name" {
  description = "Record prefix (subdomain) for failover DNS record."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{1,63}$", var.record_name))
    error_message = "record_name must contain lowercase letters, numbers, or hyphens."
  }
}

variable "primary_target_fqdn" {
  description = "Primary target CNAME value."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9.-]+\\.?$", var.primary_target_fqdn))
    error_message = "primary_target_fqdn must be a valid DNS name."
  }
}

variable "secondary_target_fqdn" {
  description = "Secondary target CNAME value."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9.-]+\\.?$", var.secondary_target_fqdn))
    error_message = "secondary_target_fqdn must be a valid DNS name."
  }
}

variable "health_check_path" {
  description = "HTTPS path to check on the primary endpoint."
  type        = string
  default     = "/"

  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "health_check_path must start with '/'."
  }
}

variable "tags" {
  description = "Tags applied to the Route53 health check."
  type        = map(string)
  default     = {}
}
