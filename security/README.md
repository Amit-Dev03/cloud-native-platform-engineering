# Software supply-chain security

CI order:
1. TruffleHog scans repository history for secrets.
2. Trivy scans source filesystem and built container image.
3. Syft creates an SPDX JSON SBOM.
4. Cosign signs the immutable image digest.
5. Jenkins pushes the image and updates the GitOps image tag.

## Cosign key setup (lab)

Generate a key pair on a trusted workstation:
```bash
cosign generate-key-pair
```
Store `cosign.key` only in Jenkins Credentials (Secret file or secret text as appropriate). Never commit it. Copy only the public key into the Kyverno policy after replacing the placeholder.

The included Kyverno policy is an enforcement example, not ready to enforce until the real public key is configured and the installed Kyverno version supports the policy API. Test first in Audit mode in a disposable namespace. ECR image signature storage/OCI referrer behavior must be validated with the selected Cosign and ECR configuration.
