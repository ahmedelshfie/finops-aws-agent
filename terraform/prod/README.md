# PROD stack

This folder deploys the active primary regional environment.

## Deployment workflow

1. Copy `backend.tf.example` to `backend.tf` and set the state bucket + lock table.
2. Copy `terraform.tfvars.example` to `terraform.tfvars` and fill required values.
3. Run quality checks before apply:
   - `terraform fmt -recursive`
   - `terraform init`
   - `terraform validate`
   - `terraform plan -out tfplan`
4. Apply after review:
   - `terraform apply tfplan`

## Production safety defaults

- Critical resources use `prevent_destroy` when `enable_termination_protection = true` (default).
- Artifact and CloudTrail buckets are encrypted, versioned, and private.
- CloudTrail, Lambda logs, and alarms are enabled by default.
- Governance tags (`Owner`, `CostCenter`, `Application`) are required.
