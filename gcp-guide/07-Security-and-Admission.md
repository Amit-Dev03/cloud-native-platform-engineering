# 7. Security and Admission

## Purpose

Protect secrets, source, dependencies, container images, and Kubernetes admission rather than adding security only at deployment.

```mermaid
flowchart LR
    Git[Git history] --> TruffleHog[Secret scan]
    Source[Source] --> TrivySource[Source scan]
    Image[Container image] --> TrivyImage[Image scan]
    Image --> Syft[SBOM]
    Image --> Digest[Immutable digest]
    Digest --> Cosign[Signing]
    Cosign --> Registry[Artifact Registry]
    Registry --> Kyverno[Admission verification]
    Kyverno --> Pod[Kubernetes Pod]
```

## Security stages

| Tool | Question answered |
|---|---|
| TruffleHog | Does Git history contain exposed secrets? |
| Trivy | Are source dependencies or image packages vulnerable? |
| Syft | What components and dependencies are inside the image? |
| Cosign | Is this exact immutable digest signed by a trusted key? |
| Kyverno | Is this Pod admitted according to cluster policy? |
| Binary Authorization | Is this GCP image allowed under a Google attestation policy? |

## Secret and source scanning

```bash
trufflehog git file:///$(pwd) --no-update --fail
trivy fs --exit-code 1 --severity HIGH,CRITICAL .
```

Only fail builds after a risk threshold is agreed. Record false positives and suppressions with expiry and ownership.

## Image scanning and SBOM

```bash
trivy image --exit-code 1 --severity HIGH,CRITICAL "$IMAGE"
syft "$IMAGE" -o spdx-json=sbom.spdx.json
```

An SBOM proves inventory. A vulnerability scan evaluates known findings. They provide related but different evidence.

## Signing

```bash
cosign generate-key-pair
cosign sign --yes --key cosign.key "$IMAGE@$DIGEST"
cosign verify --key cosign.pub "$IMAGE@$DIGEST"
```

Store private key material in Jenkins or Secret Manager. Never commit it. Public key configuration belongs in policy and infrastructure.

## Kyverno

Install cleanly:

```bash
helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update
helm upgrade --install kyverno kyverno/kyverno \
  --namespace kyverno --create-namespace --version 3.5.2 \
  --set crds.install=true --wait
```

Start in Audit mode:

1. Install policy.
2. Observe policy reports.
3. Test signed image.
4. Test unsigned image.
5. Validate exceptions.
6. Switch Enforce only after proven behavior.

For large CRDs, use server-side apply.

## Binary Authorization alternative

Binary Authorization can complement or replace Kyverno image verification in GKE:

- Configure attestors.
- Sign or attest images.
- Test dry-run behavior.
- Define break-glass policy.
- Integrate exception and incident review.

## Troubleshooting

| Symptom | Diagnose |
|---|---|
| Scanner blocked build | Severity threshold, tool version, or vulnerability result |
| Cosign verify fails | Wrong digest, wrong key, referrer, or registry behavior |
| Kyverno fails startup | Missing CRDs, orphaned ClusterRoles, or ownership conflict |
| Admission unexpectedly blocked | Policy namespace match or excluded group configuration |
| Private key committed | Rotate immediately and remove history |

**Detailed source:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)
