# 07 — Supply-chain security revision guide

## Security chain
Detect secrets -> scan source -> build -> scan image -> generate SBOM -> sign artifact -> verify signature at admission.

## Trust model
Jenkins private signing key must remain secret. Kyverno needs the corresponding public key. A signed image proves possession of a signing key, not that the image is vulnerability-free. Scanning and signing solve different problems.

## Enforcement rollout
Start Kyverno in Audit mode, verify policy reports, test signed and unsigned images, then enforce. Never apply a policy containing a placeholder key in Enforce mode.

## Questions
- What is an SBOM?
- What does Cosign sign?
- Why verify image signatures at admission?
- Why is vulnerability scanning not a substitute for provenance?
