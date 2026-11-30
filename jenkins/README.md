# Jenkins setup

Required Jenkins plugins:
- Pipeline
- Git
- Credentials Binding
- AWS Credentials (for `AmazonWebServicesCredentialsBinding`)
- Workspace Cleanup

Required agent tools:
- Docker daemon access (prefer a dedicated isolated build agent)
- AWS CLI v2
- Cosign CLI
- Git
- `sed`

Create Jenkins credentials:
| ID | Type | Purpose |
|---|---|---|
| `aws-jenkins-credentials` | AWS credentials | Push to ECR and query image digest |
| `aws-account-id` | Secret text | AWS account ID |
| `cosign-private-key` | Secret file | Cosign private key |
| `cosign-password` | Secret text | Cosign key password |
| `gitops-write-token` | Username/password or supported Git credential | Push updated GitOps tag |

Use a least-privilege IAM policy scoped to the single ECR repository. Do not use administrator credentials. A production implementation should use short-lived OIDC federation instead of long-lived AWS access keys.

The Jenkinsfile uses floating scanner image tags for readability in this lab. Pin scanner images by version and digest for reproducible CI. The GitOps update assumes Jenkins checks out this repository and has write access to `main`; for stronger separation, split app source and environment configuration into separate repositories and use a reviewed promotion pull request.
