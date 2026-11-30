# Terraform bootstrap — revision notes

This folder creates and hardens the S3 bucket used for Terraform remote state. It is intentionally separate from `environments/dev`.

Known bucket: `cloud-native-platform-tfstate-413816840702-ap-south-1`
Region: `ap-south-1`
Account: `413816840702`
State key: `bootstrap/terraform.tfstate`

Resources: S3 bucket, versioning, AES256 encryption, public access block, bucket ownership controls, HTTPS-only bucket policy.

The S3 backend uses `use_lockfile = true`. Keep `.terraform.lock.hcl` in version control; never commit `.terraform/`, state files, credentials, or private keys.

Verify before proceeding:
```bash
aws s3api head-bucket --bucket cloud-native-platform-tfstate-413816840702-ap-south-1
aws s3api get-bucket-versioning --bucket cloud-native-platform-tfstate-413816840702-ap-south-1
aws s3 ls s3://cloud-native-platform-tfstate-413816840702-ap-south-1/bootstrap/
terraform init -backend-config=backend.hcl
terraform state list
terraform plan
```

The bootstrap state migration was previously reported as "done" without command output, so independently verify the remote object and state before relying on it. Do not destroy this bucket as part of dev teardown.
