# 1. Service Mapping and Prerequisites

## Purpose

Understand what each AWS concept becomes on Google Cloud, and establish a secure local and GCP working environment.

```mermaid
mindmap
  root((Cloud Platform))
    Identity
      IAM
      Workload Identity Federation
      Workload Identity
    Networking
      VPC
      Subnets
      Cloud Router
      Cloud NAT
    Compute
      GKE
      Private nodes
    Registry
      Artifact Registry
    Delivery
      Jenkins
      Argo CD
      Argo Rollouts
    Operations
      Prometheus
      Grafana
      Loki
      Tempo
      Chaos Mesh
```

## AWS-to-GCP mapping

| AWS concept | GCP concept | Responsibility |
|---|---|---|
| IAM | Cloud IAM | Authorize Google API operations |
| IAM Roles for Service Accounts | Workload Identity | Bind pod identities to Google service accounts |
| VPC and subnets | VPC and regional subnets | Private network and IP allocation |
| NAT Gateway | Cloud NAT | Egress for private nodes |
| EKS | GKE | Managed Kubernetes control plane |
| ECR | Artifact Registry | Store container images |
| S3 | Cloud Storage | Terraform state and durable object storage |
| EKS access entry | GKE IAM/RBAC | Authenticate and authorize cluster access |
| ALB/NLB | GKE Gateway or Google Load Balancer | External traffic |
| CloudWatch | Cloud Logging/Monitoring | Managed telemetry alternatives |
| X-Ray | Cloud Trace | Distributed tracing |
| Secrets Manager | Secret Manager | Secret storage |

## Prerequisite tools

```bash
gcloud --version
terraform version
kubectl version --client
helm version
docker version
git --version
```

Optional tools:

```bash
cosign version
trivy --version
syft --version
trufflehog --version
```

## Authenticate

```bash
gcloud auth login
gcloud auth application-default login
gcloud config set project <project-id>
gcloud config set compute/region asia-south1
gcloud auth list
```

Verify:

```bash
gcloud config get-value project
gcloud projects describe <project-id>
gcloud auth application-default print-access-token >/dev/null
```

ADC is for Google SDK and Terraform operations. The `gcloud` account, ADC, Jenkins service identity, workload pod identity, and Terraform identity are separate identities.

## Enable APIs

```bash
gcloud services enable \
  compute.googleapis.com \
  container.googleapis.com \
  artifactregistry.googleapis.com \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  cloudresourcemanager.googleapis.com \
  serviceusage.googleapis.com \
  secretmanager.googleapis.com \
  logging.googleapis.com \
  monitoring.googleapis.com \
  cloudtrace.googleapis.com
```

## Identity checklist

- Billing is linked.
- Terraform principal can create the required resources.
- Jenkins uses a dedicated identity.
- Runtime pods use Workload Identity.
- Engineers use personal or federated identities.
- Administrator and platform identities are separate.
- No downloaded service-account JSON is stored in Git.

## Troubleshooting

| Symptom | Diagnose |
|---|---|
| Permission denied | Wrong project, identity, API, or IAM role |
| API disabled | `gcloud services list --enabled` |
| Terraform cannot access project | ADC identity and project configuration |
| Billing denied | Billing account not linked |
| Quota exhausted | CPU, IP, GKE, NAT, or load balancer quota |

## Proof of completion

- Correct project is active.
- ADC works.
- Billing is linked.
- Required APIs are enabled.
- Terraform can query project data.
- The project ID and region are recorded outside source code.

**Detailed source:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)
