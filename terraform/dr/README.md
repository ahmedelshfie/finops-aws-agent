# DR stack

This folder deploys the warm-standby disaster recovery regional environment.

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

## DR defaults

- Uses the same hardened module as production with `environment = "dr"`.
- Security, logging, encryption, and tagging controls mirror production.
- Route 53 failover should be deployed separately from `terraform/global` after both regional stacks are live.
