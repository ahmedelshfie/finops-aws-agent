# Global Route 53 failover stack

Deploy this stack **after** `prod` and `dr` are successfully applied.

This stack reads the two remote states and creates a primary/secondary Route 53 failover record.

## Deployment workflow

1. Copy `backend.tf.example` to `backend.tf` and set state bucket + lock table.
2. Copy `terraform.tfvars.example` to `terraform.tfvars` and fill hosted zone + remote state locations.
3. Run:
   - `terraform fmt -recursive`
   - `terraform init`
   - `terraform validate`
   - `terraform plan -out tfplan`
   - `terraform apply tfplan`

## Notes

- The hosted zone must already exist.
- `prod_state_*` and `dr_state_*` must point to valid remote Terraform state objects.
- Governance tags (`Owner`, `CostCenter`, `Application`) are required.
