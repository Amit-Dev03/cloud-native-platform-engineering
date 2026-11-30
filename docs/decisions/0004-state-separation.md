# ADR 0004: Separate Terraform state keys

**Status:** Accepted

The existing S3 bucket is reused, but state keys are isolated:
- `bootstrap/terraform.tfstate`
- `dev/terraform.tfstate`

This prevents the dev environment from taking ownership of bootstrap resources. The S3 bucket is not declared as a resource in the dev state.
