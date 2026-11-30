# 4. Artifact Registry and Jenkins CI

## Purpose

Create an immutable application artifact pipeline and a clear CI/CD boundary.

```mermaid
flowchart LR
    Git[Source repository] --> Jenkins[Jenkins CI]
    Jenkins --> Secret[Secret scan]
    Jenkins --> Source[Filesystem scan]
    Jenkins --> Build[Docker build]
    Build --> Push[Artifact Registry]
    Push --> Scan[Image scan]
    Scan --> SBOM[SPDX SBOM]
    SBOM --> Sign[Cosign digest signature]
    Sign --> GitOps[Update Helm tag in Git]
```

## Artifact Registry

```bash
gcloud artifacts repositories create cnpe-lab \
  --repository-format=docker \
  --location=asia-south1 \
  --description="Cloud-native platform sample images"

gcloud auth configure-docker asia-south1-docker.pkg.dev
```

Build and push:

```bash
export PROJECT_ID=<project-id>
export REGION=asia-south1
export REPOSITORY=cnpe-lab
export TAG="lab-$(date +%Y%m%d%H%M%S)"
export IMAGE="$REGION-docker.pkg.dev/$PROJECT_ID/$REPOSITORY/sample-app:$TAG"

docker build -t "sample-app:$TAG" application/
docker tag "sample-app:$TAG" "$IMAGE"
docker push "$IMAGE"
```

Verify:

```bash
gcloud artifacts docker images list "$REGION-docker.pkg.dev/$PROJECT_ID/$REPOSITORY"
```

Add lifecycle cleanup, but retain signed and auditable images according to policy.

## Jenkins responsibilities

1. Checkout source.
2. Scan Git history for secrets.
3. Scan source files.
4. Build the container.
5. Push to Artifact Registry.
6. Scan the built image.
7. Generate SBOM.
8. Sign the immutable digest.
9. Update the Helm image tag in Git.

Jenkins owns CI. It should not become the normal Kubernetes deployment authority.

## Jenkins identity

Preferred options:

- Jenkins on GKE with Workload Identity
- Jenkins on a VM with a dedicated Google service account
- Workload Identity Federation for external Jenkins

Avoid downloaded service-account keys. If keys exist temporarily:

- Store outside Git
- Restrict permissions
- Rotate and audit
- Replace with federation

## Required credentials

| Credential | Purpose |
|---|---|
| GCP project ID | Target project |
| GCP region | Registry location |
| Artifact Registry write identity | Push and inspect images |
| Cosign private key | Sign digest |
| Cosign password | Unlock signing key |
| Git write credential | Update desired Helm value |

## CI verification

Capture and archive:

- TruffleHog results
- Trivy source results
- Image scan results
- SPDX SBOM
- Signed image digest
- Public key fingerprint
- Git commit ID
- Jenkins build ID

## Troubleshooting

| Symptom | Check |
|---|---|
| Docker denied | `gcloud auth configure-docker` and registry IAM |
| Jenkins denied | Identity, registry role, Workload Identity |
| Image missing | Region, repository, project, and tag |
| SBOM missing | Syft tool or image export |
| Signature missing | Digest, key, password, and Cosign |
| Git push denied | Git credential and branch protection |

**Detailed source:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)
