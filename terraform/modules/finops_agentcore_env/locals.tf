locals {
  name_prefix       = lower(replace("${var.project_name}-${var.environment}", "_", "-"))
  runtime_name_safe = replace(lower("${var.project_name}_${var.environment}_runtime"), "-", "_")

  tags = merge(
    {
      Project          = var.project_name
      Environment      = var.environment
      Region           = var.region
      ManagedBy        = "Terraform"
      Architecture     = "FinOps-AgentCore"
      DataClass        = "Internal"
      DisasterRecovery = var.environment == "dr" ? "Standby" : "Primary"
    },
    var.tags
  )
}
