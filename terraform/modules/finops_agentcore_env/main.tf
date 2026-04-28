data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

resource "random_id" "suffix" {
  byte_length = 4
}

resource "random_string" "cognito_domain" {
  length  = 6
  upper   = false
  special = false
}

locals {
  cognito_domain_prefix = coalesce(var.cognito_domain_prefix, "${local.name_prefix}-${random_string.cognito_domain.result}")
  app_branch_fqdn       = "${aws_amplify_branch.main.branch_name}.${aws_amplify_app.this.default_domain}"
  gateway_discovery_url = "https://cognito-idp.${var.region}.amazonaws.com/${aws_cognito_user_pool.this.id}"
  gateway_scopes        = ["${aws_cognito_resource_server.gateway.identifier}/read", "${aws_cognito_resource_server.gateway.identifier}/write"]
  default_callback_url  = element(var.cognito_callback_urls, 0)
  default_logout_url    = element(var.cognito_logout_urls, 0)
}
