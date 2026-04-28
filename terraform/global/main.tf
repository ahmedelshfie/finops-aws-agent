data "terraform_remote_state" "prod" {
  backend = "s3"

  config = {
    bucket = var.prod_state_bucket
    key    = var.prod_state_key
    region = var.prod_state_region
  }
}

data "terraform_remote_state" "dr" {
  backend = "s3"

  config = {
    bucket = var.dr_state_bucket
    key    = var.dr_state_key
    region = var.dr_state_region
  }
}

module "route53_failover" {
  source = "../modules/route53_failover"

  zone_name             = var.hosted_zone_name
  record_name           = var.record_name
  primary_target_fqdn   = data.terraform_remote_state.prod.outputs.app_branch_fqdn
  secondary_target_fqdn = data.terraform_remote_state.dr.outputs.app_branch_fqdn
  health_check_path     = var.health_check_path
  tags                  = var.tags
}
