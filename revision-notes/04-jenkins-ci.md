# 04 — Jenkins CI revision guide

## Pipeline stages
Checkout -> secret scan -> filesystem scan -> build -> push -> image scan -> SBOM -> sign -> update GitOps desired image.

## Tools
- TruffleHog: secret detection.
- Trivy: vulnerability scanning.
- Syft: SBOM generation.
- Cosign: artifact signing.
- ECR: image registry.

## Security principles
Use a dedicated isolated build agent, least-privilege IAM, protected Git branches, short-lived AWS credentials where possible, immutable tags, and protected signing keys. Do not store credentials in source code.

## CI versus CD
CI builds and verifies an artifact. Argo CD performs CD by reconciling manifests from Git. Jenkins does not directly `kubectl apply` application resources.

## Questions
- Why generate an SBOM?
- What is the difference between image scanning and signing?
- Why deploy by digest or immutable tag?
- Why should Jenkins avoid broad cluster-admin credentials?
