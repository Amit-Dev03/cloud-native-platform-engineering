# 01 — Terraform bootstrap revision guide

## Objective
Understand why Terraform needs a remote state backend before managing shared infrastructure.

## Concepts
- Terraform configuration describes desired infrastructure.
- Provider configures the AWS API client.
- Data source reads existing information without creating it.
- Resource manages lifecycle.
- Local state records resource bindings.
- S3 backend stores state remotely; versioning supports recovery.
- `use_lockfile = true` uses S3 lock objects to coordinate concurrent operations.

## Existing bootstrap resources
S3 bucket, versioning, server-side encryption (AES256), public-access block, bucket ownership controls, and bucket policy denying insecure transport.

## State separation
`bootstrap/terraform.tfstate` belongs to bootstrap. The dev stack uses `dev/terraform.tfstate`. A backend key is a logical object path, not a second bucket.

## Recreate from memory
1. Configure required Terraform and AWS provider versions.
2. Configure AWS provider region and default tags.
3. Read account identity using `aws_caller_identity`.
4. Derive globally unique bucket name from project/account/region.
5. Create S3 bucket and harden it.
6. Export bucket/account/region outputs.
7. Initialize locally, apply, inspect outputs.
8. Add partial S3 backend configuration and migrate state.
9. Verify remote object and `terraform state list`.

## Commands
```bash
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
terraform output
terraform init -migrate-state -backend-config=backend.hcl
terraform state list
aws s3 ls s3://BUCKET/bootstrap/
```

## Safety
Never delete the state bucket as ordinary cleanup. Do not commit state, credentials, or local backend configuration containing secrets. Commit `.terraform.lock.hcl`.

## Interview questions
- Why is remote state important for teams?
- What does state locking prevent?
- Why enable bucket versioning?
- Why separate state keys by environment?
- What is the difference between a data source and a resource?
