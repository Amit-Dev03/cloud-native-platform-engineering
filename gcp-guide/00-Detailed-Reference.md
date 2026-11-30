# Cloud-Native Platform Engineering on Google Cloud (GKE Edition)

> **Purpose:** Recreate this repository's complete AWS platform engineering design on Google Cloud with an equivalent architecture, implementation sequence, operational workflow, and troubleshooting model.
>
> **Companion guide:** [`CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md`](../CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md)
>
> **Scope:** Terraform, Google Cloud VPC, GKE, Artifact Registry, Workload Identity, Jenkins, Argo CD, Helm, Argo Rollouts, Gateway API, Envoy Gateway, Istio, Kyverno, Prometheus, Grafana, OpenTelemetry, Loki, Tempo, and Chaos Mesh.
>
> **Principle:** Replace AWS services without changing the separation of responsibilities. Terraform owns infrastructure. Jenkins owns CI artifact production. Git owns desired deployment state. Argo CD owns Kubernetes reconciliation. Kubernetes and platform controllers own runtime behavior.

---

## 1. AWS to Google Cloud service mapping

| AWS domain | AWS implementation | Google Cloud equivalent | GCP API or resource |
|---|---|---|---|
| Identity | IAM, IAM Roles for Service Accounts | IAM, Workload Identity Federation | `iam.googleapis.com` |
| Network | VPC, public/private subnets | VPC, regional subnets | `compute.googleapis.com` |
| NAT | AWS NAT Gateway | Cloud NAT | `compute.googleapis.com` |
| Kubernetes | Amazon EKS | Google Kubernetes Engine | `container.googleapis.com` |
| Container registry | Amazon ECR | Artifact Registry | `artifactregistry.googleapis.com` |
| Remote state | S3 | Google Cloud Storage | `storage.googleapis.com` |
| State locking | S3 native lockfile | Cloud Storage lock behavior | Terraform GCS backend |
| Load balancer | AWS ELB | External Application/Network Load Balancer | GKE Gateway controller |
| Secrets | Jenkins Credentials/AWS Secrets Manager | Secret Manager | `secretmanager.googleapis.com` |
| Logs | CloudWatch/Loki | Cloud Logging/Loki | `logging.googleapis.com` |
| Metrics | CloudWatch/Prometheus | Cloud Monitoring/Prometheus | `monitoring.googleapis.com` |
| Traces | X-Ray/Tempo | Cloud Trace/Tempo | `cloudtrace.googleapis.com` |
| Container signing | Cosign/ECR signatures | Cosign/Artifact Registry | Binary Authorization optional |
| Admission | Kyverno | Kyverno | Kubernetes admission webhook |

Do not use GCP managed services as replacements by default if this project is intended to teach Kubernetes platform components. For example, keep Prometheus, Grafana, Loki, Tempo, and the OpenTelemetry Collector even if Google Cloud offers managed equivalents. Managed GCP services can later replace the lab storage and observability backends.

---

## 2. Project assumptions

Example values used in this guide:

- GCP organization: your organization
- GCP project ID: `cnpe-lab-123456`
- Region: `asia-south1` or `asia-south1-a/region-b/c`
- Environment: `dev`
- VPC name: `cnpe-dev-vpc`
- GKE cluster: `cnpe-dev-gke`
- Node pool: `cnpe-dev-primary`
- Artifact Registry: `cnpe-lab` repository
- Docker image: `asia-south1-docker.pkg.dev/cnpe-lab-123456/cnpe-lab/sample-app`
- Terraform state bucket: `cnpe-lab-123456-tfstate`
- GitHub repository: `Amit-Dev03/cloud-native-platform-engineering`

Every project ID, account, region, cluster name, DNS name, and CIDR must be replaced before applying infrastructure.

Project IDs are globally unique and cannot contain arbitrary names that conflict with another Google Cloud project.

---

## 3. What you need before starting

### Required knowledge

- Linux shell and Git
- Terraform and remote state
- Docker and container registries
- Kubernetes pods, services, deployments, namespaces, and RBAC
- Google Cloud projects, IAM, VPC, subnets, and load balancing
- DNS and TLS basics
- OpenID Connect and workload identity concepts

### Required tools

```bash
gcloud --version
terraform version
kubectl version --client
helm version
docker version
git --version
```

Optional supply-chain tools:

```bash
cosign version
trivy --version
trufflehog --version
syft --version
```

Install required tools using the official Google and vendor documentation for your operating system. Pin and document versions for reproducibility.

### Authenticate

```bash
gcloud auth login
gcloud auth application-default login
gcloud config set project cnpe-lab-123456
gcloud config set compute/region asia-south1
gcloud auth list
```

ADC is used by Terraform and some Google SDK operations. Do not confuse ADC with `gcloud` credentials or Jenkins credentials.

Verify:

```bash
gcloud config get-value project
gcloud projects describe cnpe-lab-123456
```

### Enable APIs

Enable the minimum API set:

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
  cloudkms.googleapis.com \
  logging.googleapis.com \
  monitoring.googleapis.com \
  cloudtrace.googleapis.com
```

Wait until APIs are enabled before creating Terraform resources.

### Billing and quotas

Confirm the project has:

- Billing linked
- CPU quota in the selected region
- IP quota
- GKE quota
- Artifact Registry repository capacity
- Cloud NAT egress allowance
- Load balancer quota

Check the active billing account:

```bash
gcloud beta billing projects describe cnpe-lab-123456
```

A lab project is cheaper when rebuilt and destroyed deliberately. Do not leave GKE, NAT, load balancers, disks, or public IP addresses running without monitoring cost.

---

## 4. Architecture on Google Cloud

```text
Developer
  -> GitHub repository
  -> Jenkins CI
  -> Trivy / TruffleHog / Syft / Cosign
  -> Artifact Registry

GitHub
  -> Argo CD
  -> Helm chart
  -> Argo Rollouts
  -> GKE workloads

Internet
  -> Google External Load Balancer
  -> Envoy Gateway
  -> Gateway API HTTPRoute
  -> sample application

GKE private nodes
  -> Cloud NAT for external egress
  -> VPC-native pod networking
  -> Istio east-west policy

Application telemetry
  -> OpenTelemetry Collector
  -> Tempo or Cloud Trace
  -> Loki or Cloud Logging
  -> Prometheus / Managed Prometheus
  -> Grafana

Chaos Mesh
  -> controlled failure
  -> pod recovery observation
  -> postmortem
```

### Trust boundaries

- Google Cloud IAM controls infrastructure and registry access.
- GKE authentication and Kubernetes RBAC control cluster access.
- Workload Identity controls pod access to Google APIs.
- Jenkins credentials and signing keys are high-trust CI secrets.
- Git write access can change live desired state.
- Argo CD reconciles from Git to GKE.
- Kyverno verifies admission policy.
- DNS and certificates protect external traffic.

### State boundaries

- Terraform state: Google Cloud Storage bucket
- Desired application state: Git and Helm values
- Current runtime state: GKE and Kubernetes resources
- Metrics/traces/logs: Prometheus, Loki, Tempo, or Google managed services

Do not mix Terraform state, Git desired state, and live Kubernetes state as if they were one source.

---

## 5. Repository structure for GCP

The AWS repository can be adapted with these additions:

```text
cloud-native-platform/
├── application/
├── docs/
├── gitops/
├── helm/
├── jenkins/
├── networking/
├── observability/
├── reliability/
├── revision-notes/
├── scripts/
├── security/
└── terraform/
    ├── bootstrap/
    ├── environments/
    │   └── dev/
    └── modules/
        ├── vpc/
        ├── gke/
        ├── artifact-registry/
        └── iam/
```

Recommended GCP provider files:

```text
terraform/environments/dev/providers.tf
terraform/environments/dev/backend.tf
terraform/environments/dev/backend.hcl
terraform/environments/dev/variables.tf
terraform/environments/dev/terraform.tfvars
terraform/environments/dev/main.tf
terraform/environments/dev/outputs.tf
```

Provider example:

```hcl
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}
```

Provider versions and APIs change. Run `terraform init -upgrade` intentionally and inspect upgrade diffs before adopting them.

---

## 6. Terraform bootstrap with Google Cloud Storage

Create a dedicated bootstrap module or run these resources from a bootstrap Terraform state.

### GCS backend bucket

Use a globally unique bucket name:

```bash
export PROJECT_ID="cnpe-lab-123456"
export STATE_BUCKET="${PROJECT_ID}-tfstate"

gsutil mb -p "$PROJECT_ID" -c STANDARD -l asia-south1 "gs://${STATE_BUCKET}"
gsutil versioning set on "gs://${STATE_BUCKET}"
```

For a Terraform-managed bucket, set:

- Uniform bucket-level access
- Versioning enabled
- Soft delete policy if appropriate
- No public access
- Encryption by Google-owned keys or Cloud KMS
- Retention policy only if required

Backend example:

```hcl
terraform {
  backend "gcs" {
    bucket = "cnpe-lab-123456-tfstate"
    prefix = "environments/dev"
  }
}
```

Optional external GCS backend:

```hcl
terraform {
  backend "gcs" {
  }
}
```

Initialize with:

```bash
terraform init \
  -backend-config="bucket=cnpe-lab-123456-tfstate" \
  -backend-config="prefix=environments/dev"
```

### State key separation

Use separate prefixes:

- `bootstrap/terraform.tfstate`
- `environments/dev/terraform.tfstate`

A GCS backend does not treat prefixes as environments. Terraform reads the prefix. If it is incorrect, it may manage the wrong state or appear to create duplicate resources.

### Bootstrap resources

Terraform should manage:

- GCS state bucket
- Uniform bucket access
- Versioning
- KMS key if customer-managed encryption is required
- IAM binding for a Terraform principal

Do not use a single principal for both manual infrastructure and CI. Use separate identities with separate responsibilities.

### Verify remote state

```bash
gsutil versioning get "gs://cnpe-lab-123456-tfstate"
gsutil ls "gs://cnpe-lab-123456-tfstate"
terraform state list
```

---

## 7. GCP VPC and private networking

### VPC design

Create:

- A custom mode VPC
- Private subnet for GKE nodes
- Secondary IP range for Kubernetes pods
- Secondary IP range for Kubernetes services
- Cloud Router
- Cloud NAT
- Firewall rules for required internal and health traffic

Example Terraform variables:

```hcl
variable "network_name" {
  type    = string
  default = "cnpe-dev-vpc"
}

variable "subnet_name" {
  type    = string
  default = "cnpe-dev-subnet"
}

variable "subnet_cidr" {
  type    = string
  default = "10.0.0.0/20"
}

variable "pods_cidr" {
  type    = string
  default = "10.4.0.0/14"
}

variable "services_cidr" {
  type    = string
  default = "10.8.0.0/20"
}

variable "region" {
  type    = string
  default = "asia-south1"
}
```

### VPC module resources

Create:

```hcl
resource "google_compute_network" "this" {
  name                    = var.network_name
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "this" {
  name          = var.subnet_name
  ip_cidr_range = var.subnet_cidr
  region        = var.region
  network       = google_compute_network.this.id

  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = var.pods_cidr
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = var.services_cidr
  }
}

resource "google_compute_router" "this" {
  name    = "${var.network_name}-router"
  region  = var.region
  network = google_compute_network.this.id
}

resource "google_compute_router_nat" "this" {
  name                               = "${var.network_name}-nat"
  router                             = google_compute_router.this.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
}
```

### GKE private nodes

For private nodes:

- Enable `enable_private_nodes`
- Set a private cluster endpoint policy appropriate for the workstation or VPN
- Configure master authorized networks
- Enable private Google access for the subnet
- Configure Cloud NAT for external egress
- Use VPC-native networking with pod and service ranges

Example GKE networking concepts:

```hcl
network = google_compute_network.this.name
subnetwork = google_compute_subnetwork.this.name

ip_allocation_policy {
  cluster_secondary_range_name  = "pods"
  services_secondary_range_name = "services"
}

private_cluster_config {
  enable_private_nodes    = true
  enable_private_endpoint = false
  master_ipv4_cidr_block  = "172.16.0.0/28"
}
```

Use `enable_private_endpoint = true` only with Cloud Interconnect, VPN, bastion, or a private workstation path.

### Firewall planning

A custom VPC does not need overly broad ingress. Document rules for:

- Internal pod-to-pod traffic
- GKE control plane to nodes
- Node-to-Internet through Cloud NAT
- Health checks
- Load balancer traffic
- SSH only through a controlled mechanism

Verify:

```bash
gcloud compute networks subnets list --project cnpe-lab-123456
gcloud compute routers list --project cnpe-lab-123456
gcloud compute routers nats list --router=<router-name> --router-region=asia-south1
gcloud compute firewall-rules list --project cnpe-lab-123456
```

Common networking failures:

- Incorrect pod/service secondary ranges
- NAT not attached to the subnet
- Private Google access disabled
- Firewall rules missing health checks
- Master authorized networks blocking access
- Public endpoint exposed without restriction
- CIDR overlap with a VPN or peered network

---

## 8. GKE cluster and node pool

### Cluster design

Create:

- Regional GKE cluster for higher control-plane availability
- Private nodes
- Workload Identity enabled
- Managed or standard node pool
- Network policy if intentionally required
- Managed Prometheus optionally enabled
- Release channel or pinned Kubernetes version
- Binary Authorization optionally enabled for signatures

Example GKE Terraform concepts:

```hcl
resource "google_container_cluster" "this" {
  name     = var.cluster_name
  location = var.region

  network    = google_compute_network.this.name
  subnetwork = google_compute_subnetwork.this.name

  remove_default_node_pool = true
  initial_node_count       = 1

  networking_mode = "VPC_NATIVE"

  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false
    master_ipv4_cidr_block  = "172.16.0.0/28"
  }

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }
}
```

Use the exact provider syntax for your pinned Google provider version. The `workload_pool` value is normally `${PROJECT_ID}.svc.id.goog`.

### Node pool

Example:

```hcl
resource "google_container_node_pool" "primary" {
  name       = "cnpe-dev-primary"
  location   = var.region
  cluster    = google_container_cluster.this.name
  node_count = 2

  node_config {
    machine_type = "e2-standard-4"
    disk_size_gb = 50
    disk_type    = "pd-balanced"

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }

    workload_metadata_config {
      mode = "GKE_METADATA"
    }
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}
```

For a reproducible lab, pin the GKE release channel or master/node Kubernetes version and document upgrades.

### Workload Identity

Workload Identity replaces long-lived AWS-style node credentials for application access to GCP services.

Steps:

1. Create a Kubernetes ServiceAccount.
2. Create a Google Service Account.
3. Bind IAM with `roles/iam.workloadIdentityUser`.
4. Annotate the Kubernetes ServiceAccount.
5. Test the pod with a Google API or sample Secret Manager read.

Example IAM binding:

```bash
gcloud iam service-accounts add-iam-policy-binding \
  sample-app@cnpe-lab-123456.iam.gserviceaccount.com \
  --role roles/iam.workloadIdentityUser \
  --member "serviceAccount:cnpe-lab-123456.svc.id.goog[sample-app/sample-app]"
```

Example Kubernetes annotation:

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: sample-app
  namespace: sample-app
  annotations:
    iam.gke.io/gcp-service-account: sample-app@cnpe-lab-123456.iam.gserviceaccount.com
```

---

## 9. Artifact Registry

### Create the Docker repository

```bash
gcloud artifacts repositories create cnpe-lab \
  --repository-format=docker \
  --location=asia-south1 \
  --description="Cloud-native platform sample images"
```

Verify:

```bash
gcloud artifacts repositories list --location=asia-south1
gcloud artifacts repositories describe cnpe-lab --location=asia-south1
```

### Configure Docker

```bash
gcloud auth configure-docker asia-south1-docker.pkg.dev
```

Build and push:

```bash
export PROJECT_ID="cnpe-lab-123456"
export REGION="asia-south1"
export REPOSITORY="cnpe-lab"
export TAG="lab-$(date +%Y%m%d%H%M%S)"
export IMAGE="$REGION-docker.pkg.dev/$PROJECT_ID/$REPOSITORY/sample-app:$TAG"

docker build -t "sample-app:$TAG" application/
docker tag "sample-app:$TAG" "$IMAGE"
docker push "$IMAGE"
```

List images:

```bash
gcloud artifacts docker images list \
  "${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPOSITORY}"
```

Add an Artifact Registry cleanup policy for old untagged or old digest images. Do not delete signed or retained artifacts unless the retention policy has been reviewed.

### Recommended IAM separation

- Jenkins service account or Workload Identity: push/pull Artifact Registry
- GKE node service account: pull baseline images
- Individual administrators: registry administration only
- Argo CD: Git and Helm only; no registry write access by default

Scopes and IAM should be least privilege. A service account with broad `cloud-platform` scope is not automatically least privilege; IAM roles must still be constrained.

---

## 10. Terraform GKE and Artifact Registry module layout

### Module structure

```text
terraform/modules/vpc/
├── main.tf
├── variables.tf
├── outputs.tf
└── versions.tf

terraform/modules/gke/
├── main.tf
├── variables.tf
├── outputs.tf
└── versions.tf

terraform/modules/artifact-registry/
├── main.tf
├── variables.tf
├── outputs.tf
└── versions.tf

terraform/modules/iam/
├── main.tf
├── variables.tf
├── outputs.tf
└── versions.tf
```

### Dev environment composition

```hcl
module "vpc" {
  source = "../../modules/vpc"

  project_id = var.project_id
  region     = var.region
  network_name = var.network_name
  subnet_name = var.subnet_name
  subnet_cidr = var.subnet_cidr
  pods_cidr = var.pods_cidr
  services_cidr = var.services_cidr
}

module "gke" {
  source = "../../modules/gke"

  project_id = var.project_id
  region = var.region
  cluster_name = var.cluster_name
  network = module.vpc.network_name
  subnetwork = module.vpc.subnet_name
  pods_range_name = module.vpc.pods_range_name
  services_range_name = module.vpc.services_range_name
}

module "artifact_registry" {
  source = "../../modules/artifact-registry"

  project_id = var.project_id
  region = var.region
  repository_id = var.registry_repository
}
```

### Terraform validation

```bash
cd terraform/environments/dev
terraform fmt -recursive
terraform init -reconfigure
terraform validate
terraform plan -var-file=terraform.tfvars -out=dev.tfplan
terraform show dev.tfplan
terraform apply dev.tfplan
terraform output
```

Review:

- Project ID
- Region
- VPC/subnet CIDRs
- Pod/service CIDRs
- Master CIDR
- Master authorized networks
- Private nodes
- Node machine type
- Node count
- GKE version/channel
- Workload Identity pool
- Artifact Registry repository
- IAM bindings
- Monthly cost

---

## 11. Connect to GKE

### Refresh kubeconfig

```bash
gcloud container clusters get-credentials cnpe-dev-gke \
  --region asia-south1 \
  --project cnpe-lab-123456

kubectl config current-context
kubectl get nodes -o wide
kubectl get pods -A
```

For private clusters, connect through an approved VPN, bastion, Cloud Interconnect, IAP tunnel, or private workstation.

Do not expose the GKE control plane publicly just because the private cluster is harder to reach during the first pass.

### Verification

```bash
kubectl cluster-info
kubectl get nodes -o wide
kubectl get sc
kubectl get all -A
```

Check GKE IAM and cluster RBAC separately:

- GCP IAM determines ability to call GKE APIs and get credentials.
- Kubernetes RBAC determines objects visible through the API server.
- GKE may also use IAM cluster roles or GKE Identity.

A common mistake is granting GCP IAM but not Kubernetes RBAC or cluster access, or granting cluster access but losing network connectivity to the API endpoint.

---

## 12. Jenkins CI on GCP

Jenkins responsibilities remain the same. Replace only AWS credentials and artifact operations.

### Jenkins on GCP options

- Jenkins on a dedicated VM
- Jenkins on GKE
- External Jenkins with Workload Identity Federation

For a VM Jenkins agent:

- Use a dedicated service account
- Grant only Artifact Registry writer permissions
- Grant Secret Manager access for signing secrets if used
- Do not grant project Editor or Owner
- Use a private node or tightly controlled egress

### Required credentials

| Credential ID | Type | Purpose |
|---|---|---|
| `gcp-jenkins-sa-key` | Not recommended long-term; service account key | Registry and optional GCP access |
| `gcp-project-id` | Secret text | Project ID |
| `gcp-region` | Secret text | Registry region |
| `cosign-private-key` | Secret file | Container signing |
| `cosign-password` | Secret text | Cosign key password |
| `gitops-write-token` | Git credential | Update Helm values |

The preferred Jenkins setup uses Workload Identity Federation instead of downloaded service-account keys.

### Jenkins pipeline flow

```text
Checkout
  -> TruffleHog secret scan
  -> Trivy source scan
  -> Docker build
  -> Push to Artifact Registry
  -> Trivy image scan
  -> Syft SBOM
  -> Cosign sign immutable digest
  -> Update Helm image tag in Git
  -> Argo CD sync
```

### GCP authentication example for Jenkins

```bash
gcloud auth configure-docker "$REGION-docker.pkg.dev"

IMAGE="$REGION-docker.pkg.dev/$GCP_PROJECT_ID/cnpe-lab/sample-app:$IMAGE_TAG"
docker build -t "$IMAGE" application/
docker push "$IMAGE"
```

Do not place ADC or service-account keys in Git or Jenkinsfiles.

### Jenkins agent tools

- Docker daemon access
- Google Cloud CLI
- Git
- Cosign
- Trivy
- Syft
- TruffleHog
- A text editor or `sed`

### Egress and network isolation

Jenkins should be able to reach:

- GitHub or Git provider
- Artifact Registry
- PyPI or package repositories
- Scanner and image registries
- Jenkins credential providers

Block unnecessary outbound access. Log and alert on unexpected network behavior.

Review [`jenkins/README.md`](../jenkins/README.md) and adapt AWS credentials to GCP IAM.

---

## 13. Helm packaging

Keep the application Helm chart nearly unchanged. Replace only infrastructure-specific image URI, registry credentials, OTLP endpoints, and ingress behavior.

### Example values

```yaml
image:
  repository: asia-south1-docker.pkg.dev/cnpe-lab-123456/cnpe-lab/sample-app
  tag: lab-bootstrap
  pullPolicy: IfNotPresent

rollout:
  enabled: true

podAnnotations:
  {}
```

### Render

```bash
helm lint helm/sample-app
helm template sample-app helm/sample-app \
  --namespace sample-app \
  --set image.repository=asia-south1-docker.pkg.dev/cnpe-lab-123456/cnpe-lab/sample-app \
  --set image.tag=lab-test
```

### Pod security

GKE supports Kubernetes Pod Security Admission. Keep enforcement explicit:

- `privileged`: only for a documented exception
- `baseline`: compatibility baseline
- `restricted`: strongest standard workload policy

If Istio's legacy sidecar init container requires capabilities, do not weaken the namespace to privileged accidentally. Use a documented mode-compatible Pod Security configuration.

Review [`CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md`](../CLOUD-NATIVE-PLATFORM-ENGINEERING-GUIDE.md) for the Pod Security troubleshooting lesson from EKS.

---

## 14. Argo CD on GKE

Argo CD installation is almost unchanged.

```bash
helm repo add argo https://argoproj.github.io/argo-helm
helm repo update
kubectl create namespace argocd
helm upgrade --install argocd argo/argo-cd \
  --namespace argocd \
  --version 9.1.3 \
  --values gitops/bootstrap/argocd-values.yaml \
  --wait
```

Apply the root app:

```bash
kubectl apply -f gitops/root-app.yaml
kubectl get applications -n argocd
```

Change repository URLs to the real GitHub URL.

### GKE identity for Argo CD

A public GitHub repository needs no credentials for read-only Git access, but private repositories require a credential secret or GitHub App.

For GCP resources, Argo CD usually does not need Google service-account credentials. Workload credentials are used by application workloads or explicit external controllers, not by Git reconciliation itself.

Verify:

```bash
kubectl get pods -n argocd
kubectl get applications -n argocd
kubectl describe application platform-root -n argocd
```

Access UI:

```bash
kubectl -n argocd port-forward svc/argocd-server 8080:443
```

Retrieve the initial password:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -d && echo
```

Change the initial password and configure SSO/RBAC for real use.

---

## 15. Argo Rollouts on GKE

Install through the existing app manifest or Helm:

```bash
helm repo add argo https://argoproj.github.io/argo-helm
helm repo update
helm upgrade --install argo-rollouts argo/argo-rollouts \
  --namespace argo-rollouts \
  --create-namespace \
  --version 2.40.0 \
  --wait
```

Verify:

```bash
kubectl get crd rollouts.argoproj.io
kubectl get pods -n argo-rollouts
kubectl get rollout -A
```

A sample Rollout should expose:

- Stable Service
- Canary Service
- A canary step sequence
- Rollout controller health
- ReplicaSet recreation
- Readiness probes

For traffic-weight canaries on GKE, integrate with your Gateway API implementation or Google Cloud load balancing support. Verify controller compatibility and CRD versions before use.

---

## 16. Gateway API and Envoy Gateway on GKE

### Install Gateway API CRDs

```bash
kubectl apply --server-side --force-conflicts -f \
  https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.4.0/standard-install.yaml

kubectl get crd | grep gateway.networking.k8s.io
kubectl get gatewayclass
```

### Install Envoy Gateway

```bash
helm repo add envoy-gateway oci://docker.io/envoyproxy
helm repo update
helm upgrade --install envoy-gateway oci://docker.io/envoyproxy/gateway-helm \
  --namespace envoy-gateway-system \
  --create-namespace \
  --version 1.6.1 \
  --wait
```

Apply:

```bash
kubectl apply -f networking/gatewayclass.yaml
kubectl apply -f networking/gateway.yaml
kubectl apply -f networking/httproute.yaml
```

Verify:

```bash
kubectl get gatewayclass,gateway,httproute -A
kubectl get pods -n envoy-gateway-system
kubectl get svc -n envoy-gateway-system
kubectl describe gateway public-gateway -n envoy-gateway-system
kubectl describe httproute sample-app -n sample-app
```

### GKE load balancing

Depending on Gateway controller configuration, GKE may provision:

- An external Application Load Balancer
- A regional or global external address
- An internal load balancer
- A Google-managed certificate resource

Do not assume that the Service will create every required Google Cloud resource. Inspect Gateway status, controller events, and the created Service first.

### DNS and TLS

1. Create an external DNS record.
2. Add TLS Certificate and HTTP-to-HTTPS policy.
3. Add health checks and routes.
4. Restrict source ranges if appropriate.
5. Use DNS ownership verification for Google-managed certificates.

Production application traffic should use HTTPS, not the current HTTP-only lab placeholder.

---

## 17. Istio on GKE

The Istio architecture remains separate from north-south Envoy Gateway routing.

Install through Helm or Argo CD:

```bash
helm repo add istio https://istio-release.storage.googleapis.com/charts
helm repo update
kubectl create namespace istio-system
helm upgrade --install istio-base istio/base \
  --namespace istio-system \
  --version 1.28.0 \
  --wait
helm upgrade --install istiod istio/istiod \
  --namespace istio-system \
  --version 1.28.0 \
  --wait
```

Verify:

```bash
kubectl get pods -n istio-system
kubectl get crd | grep istio.io
kubectl get peerauthentication -A
```

### Strict mTLS

Apply a namespace policy:

```yaml
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata:
  name: default
  namespace: sample-app
spec:
  mtls:
    mode: STRICT
```

If strict mTLS is enabled too early, test with a non-mesh workload before changing traffic policy. Start with `PERMISSIVE` in an isolated lab if compatibility is uncertain, then move to `STRICT` after all workloads are meshed or policy-tested.

### Istio and Pod Security

Legacy sidecar injection is the same security conflict model as on EKS: init containers may require elevated capabilities that violate `restricted` Pod Security.

For a GKE lab, choose deliberately:

- Disable injection and keep baseline/restricted enforcement
- Enable injection and use a compatible Pod Security exception policy
- Use Istio ambient mode where supported

Never fix the problem by setting every namespace to privileged.

---

## 18. Security and supply-chain on GCP

The DevSecOps pipeline concept remains unchanged.

### TruffleHog

Scan Git history:

```bash
trufflehog git file:///$(pwd) --no-update --fail
```

### Trivy

Scan source:

```bash
trivy fs --exit-code 1 --severity HIGH,CRITICAL .
```

Scan the image:

```bash
trivy image --exit-code 1 --severity HIGH,CRITICAL "$IMAGE"
```

### Syft

Generate an SBOM:

```bash
syft "$IMAGE" -o spdx-json=sbom.spdx.json
```

### Cosign

Generate a lab signing key:

```bash
cosign generate-key-pair
```

Sign the immutable digest:

```bash
DIGEST=$(gcloud artifacts docker images describe "$IMAGE" \
  --format='value(image_summary.digest)' 2>/dev/null || true)

cosign sign --yes --key cosign.key "$IMAGE@$DIGEST"
```

Artifact Registry signature storage and Cosign compatibility must be tested. Do not assume that an AWS Cosign workflow works unchanged before verifying OCI attestation/referrer behavior.

Verify:

```bash
cosign verify --key cosign.pub "$IMAGE@$DIGEST"
```

### Google Cloud secret protection

Use Secret Manager for runtime or CI secrets instead of config files:

```bash
gcloud secrets create cosign-private-key \
  --replication-policy=automatic
```

Grant Jenkins or Workload Identity access to specific secrets. Do not download secrets into Git.

### GCP Binary Authorization alternative

Binary Authorization can enforce GKE image provenance in Google Cloud. It can complement or replace a custom Kyverno image verification policy for GCP-specific deployments.

Before replacing Kyverno:

- Understand the attestor model
- Decide whether exceptions are needed
- Test in Audit or dry-run mode
- Record image digest behavior
- Validate break-glass procedures

### Kyverno

Install Kyverno with server-side apply support:

```bash
helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update
helm upgrade --install kyverno kyverno/kyverno \
  --namespace kyverno \
  --create-namespace \
  --version 3.5.2 \
  --set crds.install=true \
  --wait
```

The signature verification policy is initially Audit mode. Do not enforce until:

- The public key is configured
- Signed and unsigned tests are complete
- GCP registry behavior is verified
- The Kyverno admission controller is healthy

Verify:

```bash
kubectl get pods -n kyverno
kubectl get crd | grep -E 'kyverno.io|wgpolicyk8s.io'
kubectl get clusterpolicy
```

Clean orphaned CRDs or cluster RBAC resources only after confirming they belong to the lab and have no external policy dependencies.

---

## 19. Observability on GKE

Keep the platform components as Kubernetes workloads for learning. GCP-managed services can be added later.

### Components

- Prometheus: metrics
- Grafana: visualization
- OpenTelemetry Collector: OTLP ingestion
- Loki: logs
- Tempo: traces
- Google Cloud Monitoring: optional metrics/logs/traces integration

### Install with Argo CD

Use `gitops/platform/40-observability.yaml` and `gitops/platform/50-otel-collector.yaml`, updating storage and service endpoints for GKE as needed.

### Prometheus

Verify targets and pod discovery:

```bash
kubectl get pods -n observability
kubectl get servicemonitors -A
kubectl port-forward -n observability svc/monitoring-kube-prometheus-prometheus 9090:9090
```

Open `http://localhost:9090`.

### Grafana

```bash
kubectl port-forward -n observability svc/monitoring-grafana 3000:80
```

Open `http://localhost:3000`.

Add data sources for:

- Prometheus
- Loki
- Tempo

### Loki and Tempo storage

Do not keep Loki or Tempo filesystem storage as durable production storage.

GCP replacements:

- Loki object storage: Cloud Storage
- Tempo object storage: Cloud Storage
- Prometheus: GKE managed Prometheus or durable Prometheus storage
- Alert history: Cloud Monitoring or Alertmanager

Configure encryption, retention, IAM, network access, and backup separately.

### OpenTelemetry

Set application endpoint:

```text
http://otel-collector-opentelemetry-collector.observability.svc.cluster.local:4317
```

Verify:

```bash
kubectl get svc -n observability
kubectl logs -n observability deployment/otel-collector-opentelemetry-collector
```

Collector configuration should expose only required OTLP protocols and exporters.

### Google managed telemetry alternative

Google managed Prometheus, Cloud Logging, and Cloud Trace are managed services. A migration should preserve:

- Metric names and labels
- Trace context propagation
- Log correlation fields
- Dashboards
- Alerts
- SLO definitions
- Retention requirements

---

## 20. Chaos engineering on GKE

Install Chaos Mesh through the existing manifest and verify its CRDs:

```bash
kubectl get crd | grep chaos-mesh.org
kubectl get pods -n chaos-mesh
kubectl get podchaos -A
```

### Safe PodChaos workflow

```bash
kubectl apply -f reliability/chaos/pod-kill.yaml
kubectl get podchaos -n sample-app
kubectl get pods -n sample-app -w
kubectl delete -f reliability/chaos/pod-kill.yaml
```

Before experiment:

- Target only the sample namespace
- Define hypothesis
- Verify monitoring
- Confirm stop procedure
- Use short duration
- Remove recurring scheduler
- Record postmortem

GKE node behavior may differ from EKS because container runtime, node pool management, and autoscaler behavior differ. Verify recovery assumptions after each environment.

Complete a postmortem even if the experiment succeeds. The absence of failure is evidence that the control worked within the tested conditions.

---

## 21. Complete GCP rebuild sequence

```text
1. Create GCP project and link billing.
2. Enable required APIs.
3. Configure gcloud and Terraform authentication.
4. Create or import the Terraform state bucket.
5. Create custom VPC and regional subnets.
6. Add pod and service secondary ranges.
7. Create Cloud Router and Cloud NAT.
8. Create Artifact Registry.
9. Create GKE private cluster and node pool.
10. Configure private cluster access and master authorized networks.
11. Configure Workload Identity.
12. Get GKE kubeconfig.
13. Verify nodes and system pods.
14. Configure Docker authentication.
15. Build and push the sample image.
16. Install Argo CD.
17. Update GitHub repository URLs and image URI.
18. Apply the app-of-apps root.
19. Install and verify Gateway API CRDs.
20. Install Envoy Gateway.
21. Install Argo Rollouts.
22. Install Istio.
23. Install Kyverno in Audit mode.
24. Install observability components.
25. Instrument the application with OTLP.
26. Install Chaos Mesh.
27. Deploy the sample Rollout.
28. Test application health and external routes.
29. Run a controlled pod-kill experiment.
30. Document evidence and teardown.
```

### Terraform environment

```bash
cd terraform/environments/dev
terraform fmt -recursive
terraform init -backend-config="bucket=<state-bucket>" -backend-config="prefix=environments/dev"
terraform validate
terraform plan -var-file=terraform.tfvars -out=dev.tfplan
terraform show dev.tfplan
terraform apply dev.tfplan
terraform output
```

Do not apply until you review:

- Project and region
- CIDR overlap
- Master CIDR
- Master authorized networks
- Private cluster setting
- Node machine type
- Node count
- GKE version/channel
- Workload Identity pool
- Registry location
- IAM permissions
- Load balancer scope
- Cost

---

## 22. GCP validation checklist

### Google Cloud project

- [ ] Billing is linked
- [ ] Correct project is active
- [ ] Required APIs are enabled
- [ ] Terraform credentials are valid
- [ ] VPC and subnet exist
- [ ] Pod and service ranges exist
- [ ] Cloud NAT exists
- [ ] Firewall rules are least privilege
- [ ] Artifact Registry repository exists
- [ ] State bucket exists and is private

### GKE

- [ ] Cluster is Running
- [ ] Nodes are Ready
- [ ] Nodes are private
- [ ] VPC-native networking works
- [ ] Master authorized networks allow the operator
- [ ] Workload Identity pool is configured
- [ ] Kubeconfig is current
- [ ] Kubernetes system pods are healthy

### CI

- [ ] Jenkins agent can authenticate securely
- [ ] Source scanner runs
- [ ] Docker image builds
- [ ] Artifact Registry push succeeds
- [ ] Image scan succeeds or violations are recorded
- [ ] SBOM is archived
- [ ] Cosign signing succeeds
- [ ] GitOps values are updated through Git

### GitOps

- [ ] Argo CD pods are Running
- [ ] Root Application is Synced
- [ ] Platform Applications converge
- [ ] Image tag exists in Artifact Registry
- [ ] Rollout is Healthy
- [ ] Sample pods are Running and Ready

### Gateway and service mesh

- [ ] Gateway API CRDs exist
- [ ] Envoy Gateway is Running
- [ ] Gateway is Accepted
- [ ] HTTPRoute is Accepted
- [ ] Backend Service endpoints exist
- [ ] Load balancer has external connectivity
- [ ] DNS and certificate are configured
- [ ] Istio control plane is healthy
- [ ] Sidecar or ambient mode is compatible with Pod Security

### Security

- [ ] No private signing key is in Git
- [ ] No ADC key is in Jenkins repositories
- [ ] Kyverno starts before enforcement
- [ ] Signed and unsigned tests are complete
- [ ] Registry signature behavior is verified
- [ ] Admission policy reports are reviewed

### Observability

- [ ] Prometheus collects metrics
- [ ] Grafana opens
- [ ] OTel Collector receives application data
- [ ] Loki receives logs
- [ ] Tempo receives traces
- [ ] Application service name is present
- [ ] Retention is set
- [ ] Durable storage is configured for persistent environments

### Reliability

- [ ] Pod-kill hypothesis is documented
- [ ] Selector is narrow
- [ ] Monitoring is active
- [ ] Rollout recovers
- [ ] Experiment is deleted
- [ ] Postmortem is complete

---

## 23. GCP troubleshooting

### gcloud credentials fail

```bash
gcloud auth list
gcloud config get-value project
gcloud auth application-default print-access-token
```

Refresh credentials:

```bash
gcloud auth login
gcloud auth application-default login
gcloud config set project cnpe-lab-123456
```

Do not generate and store service-account keys as the default repair step.

### Terraform authorization fails

Check:

- ADC identity
- Active project
- Service usage
- IAM permissions
- Organization policy
- Billing
- State bucket permission

Use a dedicated Terraform principal and a least-privilege plan. Administrator credentials should only be used when explicitly validating a lab.

### GKE access is unauthorized

Check:

- GCP IAM permission to get GKE credentials
- Kubernetes RBAC
- GKE Identity or access binding
- kubeconfig context
- Current gcloud account

```bash
gcloud container clusters get-credentials cnpe-dev-gke --region asia-south1
gcloud container clusters describe cnpe-dev-gke --region asia-south1
kubectl auth can-i get pods -A
```

### Private cluster is unreachable

Check:

- Private endpoint setting
- Master authorized networks
- VPN or Cloud Interconnect
- Bastion/IAP setup
- DNS for API endpoint
- Client route or firewall

If private endpoint access is enabled, direct public access may be intentionally unavailable.

### Nodes cannot pull Artifact Registry

Check:

- Docker image URI
- Region
- Repository name
- Image digest/tag
- Node service account permissions
- Private Google access
- Cloud NAT
- Artifact Registry IAM
- Secret or Workload Identity configuration

```bash
kubectl describe pod <pod> -n <namespace>
kubectl logs <pod> -n <namespace>
gcloud artifacts docker images list asia-south1-docker.pkg.dev/cnpe-lab-123456/cnpe-lab
```

### Pod blocked by Pod Security

```bash
kubectl get namespace <namespace> --show-labels
kubectl describe pod <pod> -n <namespace>
kubectl get events -n <namespace> --sort-by=.lastTimestamp
```

Check sidecars and init containers. Workload Security, Istio mode, and namespace policy must agree.

### Argo CD OutOfSync

```bash
kubectl get applications -n argocd
kubectl describe application <name> -n argocd
kubectl get pods -n argocd
kubectl logs -n argocd deploy/argocd-repo-server
```

Check repository URL, revision, path, chart version, server-side apply, CRDs, and namespace.

### Argo Rollouts unavailable

```bash
kubectl get crd rollouts.argoproj.io
kubectl get pods -n argo-rollouts
kubectl get rollout -A
kubectl describe rollout <name> -n <namespace>
```

Confirm CRD ownership, Helm ownership, controller pod health, image availability, and readiness probes.

### Gateway API missing or not accepted

```bash
kubectl get crd | grep gateway.networking.k8s.io
kubectl get gatewayclass,gateway,httproute -A
kubectl describe gateway <gateway> -n <namespace>
kubectl describe httproute <route> -n <namespace>
```

Check CRD version, Envoy controller, Service, load balancer, DNS, TLS, and backend endpoints.

### Kyverno fails to start

Check:

- CRDs exist
- Policy CRDs use server-side apply
- ClusterRole and ClusterRoleBinding ownership is clean
- Admission and reports controllers are Running
- Existing policies do not block cluster bootstrapping

Do not delete CRDs without a backup and dependency review.

### OpenTelemetry no traces

Check:

- Application SDK is instrumented
- OTLP exporter endpoint is correct
- Protocol is HTTP or gRPC as configured
- Collector Service and pod are healthy
- Tempo or Cloud Trace exporter is configured
- Application and collector network routes exist

### Cloud NAT is expensive or underused

Check:

- NAT attached to all subnets or too broad
- Private nodes pulling large public images
- Continuous external traffic
- Reusable egress IP design
- NAT logging cost
- Whether private Google access can reach registries and APIs

### No external load balancer

Check:

- Gateway controller installation
- Gateway status
- HTTPRoute status
- Subnet type and route
- GKE load balancer permissions
- Global versus regional address behavior
- DNS record
- Health check firewall

---

## 24. GCP teardown

### Before teardown

- Export Terraform state
- Save logs and evidence
- Download required SBOMs and reports
- Delete DNS records only if created for this lab
- Record load balancer and managed certificate addresses
- Confirm no shared project resources will be deleted

### Terraform destroy

```bash
cd terraform/environments/dev
terraform plan -destroy -var-file=terraform.tfvars -out=destroy.tfplan
terraform show destroy.tfplan
terraform apply destroy.tfplan
```

Review the plan carefully before apply.

### Cleanup Kubernetes-created GCP resources

Kubernetes load balancers and disks can exist outside Terraform state. After GKE deletion, search:

```bash
gcloud compute forwarding-rules list
gcloud compute addresses list
gcloud compute health-checks list
gcloud compute target-pools list
gcloud compute disks list
gcloud compute backend-services list
gcloud compute url-maps list
gcloud compute ssl-certificates list
gcloud compute instance-groups list
```

Delete only resources owned by this lab.

### GKE cluster and node pools

Terraform destroy should remove the cluster and node pool. Independent verification:

```bash
gcloud container clusters list --project cnpe-lab-123456
gcloud compute instance-groups list --project cnpe-lab-123456
gcloud compute disks list --project cnpe-lab-123456
```

### NAT and networking

```bash
gcloud compute routers nats list --router=<router-name> --router-region=asia-south1
gcloud compute addresses list --project cnpe-lab-123456
gcloud compute networks subnets list --project cnpe-lab-123456
gcloud compute networks list --project cnpe-lab-123456
```

### Artifact Registry

Delete only after image evidence is no longer needed:

```bash
gcloud artifacts repositories delete cnpe-lab \
  --location=asia-south1 \
  --quiet
```

### Bootstrap state bucket

Do not delete the state bucket before replacing or destroying all environments that use it.

To delete the bucket after state and backups are intentionally obsolete:

```bash
gsutil rb -r "gs://cnpe-lab-123456-tfstate"
```

This permanently removes state and versioned objects. Do not run this command without a backup and explicit ownership confirmation.

### Cost-aware teardown

Common GCP costs:

- GKE control plane
- Compute Engine nodes
- Persistent disks
- Cloud NAT
- External IPs
- Load balancers
- Artifact Registry storage
- Cloud Logging/Monitoring
- Cloud Trace
- Cloud Storage
- Secrets
- Network egress

Use a lab-only project and export a billing report before project deletion:

```bash
gcloud billing projects describe cnpe-lab-123456
```

If no production resources exist in the project, deleting the GCP project may be the safest complete teardown method. Do not delete a shared project.

---

## 25. GCP study exercises

### Exercise 1: IAM versus Kubernetes RBAC

Explain:

- Which identity calls GCP APIs
- Which identity reads GKE credentials
- Which identity is recognized by Kubernetes
- Which identity is used by a pod
- Which identity pulls from Artifact Registry

### Exercise 2: Workload Identity

Without using service-account keys:

1. Create a Google Service Account.
2. Create a Kubernetes ServiceAccount.
3. Bind Workload Identity.
4. Deploy a pod.
5. Use or verify Google API access.

### Exercise 3: Private GKE

Design:

- Private node subnet
- Pod and service ranges
- Private endpoint behavior
- Master authorized networks
- Cloud NAT
- Bastion or VPN access

### Exercise 4: GCS backend

Explain:

- Why remote state is required
- Why state prefixes separate environments
- How locking works
- How versioning protects state
- Why state never enters Git

### Exercise 5: Gateway API

Explain:

- GatewayClass ownership
- Gateway listeners
- HTTPRoute matching
- Backend Services
- Google load balancer provisioning
- DNS and TLS

### Exercise 6: Istio

Explain:

- Sidecar or ambient data plane
- mTLS
- Workload identity
- Authorization policy
- Interaction with Pod Security
- Interaction with Envoy north-south routing

### Exercise 7: Supply chain

Explain:

- Artifact Registry location and cleanup
- SBOM value
- Container signing
- Digest verification
- Kyverno enforcement
- Binary Authorization
- Break-glass behavior

### Exercise 8: Observability

Correlate:

- Prometheus latency
- Loki logs
- Tempo trace
- GKE pod status
- Google Cloud Monitoring or Logging

### Exercise 9: Chaos

Run:

1. Pod-kill experiment
2. Observe pod recreation
3. Observe Rollout behavior
4. Stop the experiment
5. Write a postmortem

---

## 26. GCP interview questions

- Why does GKE use Workload Identity instead of node-wide service-account keys?
- What is the difference between GCP IAM and Kubernetes RBAC?
- What is VPC-native Kubernetes networking?
- How do private GKE nodes reach Artifact Registry and public package repositories?
- What does Cloud NAT solve and what does it not solve?
- Why are pod and service CIDRs separate from the node subnet?
- Why use a GCS prefix for each environment?
- How does GKE differ from EKS in node identity and network integration?
- How does Gateway API provision external load balancing on GKE?
- How does Istio east-west traffic differ from Envoy north-south traffic?
- What is the difference between Kyverno and Binary Authorization?
- How should Jenkins use GCP credentials?
- Why is Workload Identity Federation preferable to long-lived keys?
- How is a container digest used for signing and deployment?
- What telemetry is required for SLOs?
- Why can Loki and Tempo lose data with filesystem storage?
- How do you isolate chaos in a GKE namespace?
- How do you safely destroy GKE-created load balancers and disks?

---

## 27. Definition of a complete GCP platform

The GCP project is complete when:

- Terraform recreates the VPC and GKE cluster
- Private nodes run in the VPC
- Workload Identity replaces broad service-account keys
- Artifact Registry stores application images
- Jenkins builds, scans, signs, and publishes
- Argo CD reconciles Git to GKE
- Argo Rollouts demonstrates canary delivery
- Gateway API routes external traffic
- Istio provides or documents east-west security
- Kyverno or Binary Authorization provides admission controls
- Prometheus, Loki, Tempo, Grafana, and OTel provide telemetry
- Chaos Mesh demonstrates recovery
- Postmortems document evidence and follow-up actions
- Terraform and Kubernetes-created GCP resources can be destroyed

### Final reminder

Rebuild the platform more than once.

On every rebuild, change one assumption:

- Public versus private GKE endpoint
- One versus multiple NAT gateways
- E2 versus N2 node machines
- Sidecar versus ambient Istio
- Kyverno versus Binary Authorization
- Filesystem versus Cloud Storage observability
- Chaos on one pod versus one node pool

Document what changed and why.
