# GCP Cloud-Native Platform Engineering Guide

> **Purpose:** A first-principles guide for rebuilding the same platform-engineering architecture on Google Cloud.
>
> **Companion AWS guide:** [`../CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md`](../CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md)
>
> **Complete detailed reference:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)

## Start here

Use this folder like a mind map:

```text
Prerequisites
  -> AWS-to-GCP service mapping
  -> Google Cloud identity
  -> Terraform state

Infrastructure
  -> VPC
  -> Cloud NAT
  -> GKE private cluster
  -> Workload Identity
  -> Artifact Registry

Delivery
  -> Application container
  -> Jenkins CI
  -> Helm packaging
  -> Argo CD GitOps
  -> Argo Rollouts

Traffic
  -> Gateway API
  -> Envoy Gateway
  -> external load balancing
  -> Istio east-west security

Trust and operations
  -> Trivy, TruffleHog, Syft, Cosign
  -> Kyverno or Binary Authorization
  -> Prometheus, Loki, Tempo, Grafana
  -> Chaos Mesh
  -> Postmortems
  -> teardown
```

## Chapter index

| Chapter | Mind-map topic | Learn and demonstrate |
|---|---|---|
| [`01-Service-Mapping-and-Prerequisites.md`](01-Service-Mapping-and-Prerequisites.md) | AWS vs GCP map, authentication, APIs | Configure a project and verify identity |
| [`02-Terraform-State-and-VPC.md`](02-Terraform-State-and-VPC.md) | GCS state, VPC, Cloud NAT | Build repeatable network foundations |
| [`03-GKE-and-Workload-Identity.md`](03-GKE-and-Workload-Identity.md) | GKE, private nodes, pod/service ranges | Connect securely and identify workloads |
| [`04-Artifact-Registry-and-Jenkins.md`](04-Artifact-Registry-and-Jenkins.md) | Artifact publishing and CI | Build, scan, sign, and publish images |
| [`05-Helm-ArgoCD-and-Rollouts.md`](05-Helm-ArgoCD-and-Rollouts.md) | GitOps and canary delivery | Deploy from Git and observe rollout |
| [`06-Gateway-Istio-and-Traffic.md`](06-Gateway-Istio-and-Traffic.md) | North-south and east-west traffic | Route external and secure internal traffic |
| [`07-Security-and-Admission.md`](07-Security-and-Admission.md) | Supply chain and admission | Scan, sign, attest, and enforce |
| [`08-Observability-and-Reliability.md`](08-Observability-and-Reliability.md) | Metrics, logs, traces, chaos | Correlate failures and recovery |
| [`09-Validation-Troubleshooting-and-Teardown.md`](09-Validation-Troubleshooting-and-Teardown.md) | Rebuild proof and cleanup | Validate, diagnose, and destroy safely |

## Recommended order

1. Service mapping
2. Google Cloud prerequisites
3. GCS Terraform state
4. VPC, subnets, and Cloud NAT
5. GKE private cluster
6. Artifact Registry
7. Jenkins CI
8. Helm
9. Argo CD
10. Argo Rollouts
11. Gateway API and Envoy Gateway
12. Istio
13. Security policies
14. Observability
15. Chaos and postmortems
16. Full teardown

## The control flow

```mermaid
flowchart LR
    A[Developer] --> B[GitHub]
    B --> C[Jenkins CI]
    C --> D[Trivy + TruffleHog + Syft]
    D --> E[Cosign]
    E --> F[Artifact Registry]

    B --> G[Argo CD]
    G --> H[Helm]
    H --> I[Argo Rollouts]
    I --> J[GKE Workloads]

    K[Internet] --> L[Envoy Gateway]
    L --> M[Gateway API HTTPRoute]
    M --> J

    J --> N[Istio]
    J --> O[OpenTelemetry]
    O --> P[Tempo]
    O --> Q[Loki]
    J --> R[Prometheus]
    R --> S[Grafana]

    T[Chaos Mesh] --> J
```

## Study method

For each chapter:

1. Draw the architecture before running commands.
2. Identify the source of truth.
3. Apply or inspect one layer.
4. Run a positive test.
5. Introduce one controlled failure.
6. Diagnose from events and logs.
7. Fix the source of truth and reconcile.
8. Record evidence.
9. Explain the concept aloud.

## Detailed reference

[`00-Detailed-Reference.md`](00-Detailed-Reference.md) contains the full GCP runbook, Terraform examples, command sequences, troubleshooting matrix, teardown commands, exercises, and interview questions.
