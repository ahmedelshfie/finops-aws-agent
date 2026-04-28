resource "aws_amplify_app" "this" {
  name        = "${local.name_prefix}-web"
  platform    = "WEB"
  repository  = var.amplify_repository_url
  oauth_token = var.amplify_oauth_token

  # Build spec for a Vite-based React/TypeScript SPA
  build_spec = <<-YAML
    version: 1
    frontend:
      phases:
        preBuild:
          commands:
            - npm ci
        build:
          commands:
            - npm run build
      artifacts:
        baseDirectory: dist
        files:
          - '**/*'
      cache:
        paths:
          - node_modules/**/*
  YAML

  # Environment variables match VITE_ prefix convention used by the frontend (import.meta.env.VITE_*)
  environment_variables = {
    VITE_AWS_REGION                  = var.region
    VITE_USER_POOL_ID                = aws_cognito_user_pool.this.id
    VITE_USER_POOL_CLIENT_ID         = aws_cognito_user_pool_client.web.id
    VITE_IDENTITY_POOL_ID            = aws_cognito_identity_pool.this.id
    VITE_COGNITO_DOMAIN              = "${aws_cognito_user_pool_domain.this.domain}.auth.${var.region}.amazoncognito.com"
    VITE_COGNITO_REDIRECT_SIGN_IN    = local.default_callback_url
    VITE_COGNITO_REDIRECT_SIGN_OUT   = local.default_logout_url
    VITE_COGNITO_SCOPES              = join(",", var.cognito_web_scopes)
    VITE_AGENT_RUNTIME_ENDPOINT_ARN  = aws_bedrockagentcore_agent_runtime_endpoint.this.agent_runtime_endpoint_arn
  }

  tags = local.tags
}

resource "aws_amplify_branch" "main" {
  app_id      = aws_amplify_app.this.id
  branch_name = "main"
  stage       = upper(var.environment == "prod" ? "PRODUCTION" : "BETA")
  framework   = "React"

  enable_auto_build = false
  tags              = local.tags
}
