# Cloud-Native Platform Engineering: Complete Learning Guide

> **Purpose:** This is the master runbook and study guide for recreating, operating, breaking, debugging, and extending this project from first principles.
>
> **Scope:** The project demonstrates AWS infrastructure, EKS, Docker, CI/CD, GitOps, progressive delivery, Gateway API, Istio, supply-chain security, observability, chaos engineering, and operational documentation.
>
> **How to study:** Rebuild it from zero more than once. On each pass, recreate only one layer, validate it, deliberately introduce one failure, diagnose it, fix it, and document what you learned.

---

## Table of contents

1. [What this project teaches](#1-what-this-project-teaches)
2. [The learning model](#2-the-learning-model)
3. [Prerequisites](#3-prerequisites)
4. [Architecture](#4-architecture)
5. [Repository navigation](#5-repository-navigation)
6. [Phase 1: Application](#6-phase-1-application)
7. [Phase 2: Terraform bootstrap](#7-phase-2-terraform-bootstrap)
8. [Phase 3: AWS VPC](#8-phase-3-aws-vpc)
9. [Phase 4: Amazon EKS and ECR](#9-phase-4-amazon-eks-and-ecr)
10. [Phase 5: Jenkins CI](#10-phase-5-jenkins-ci)
11. [Phase 6: Helm packaging](#11-phase-6-helm-packaging)
12. [Phase 7: Argo CD and GitOps](#12-phase-7-argo-cd-and-gitops)
13. [Phase 8: Argo Rollouts](#13-phase-8-argo-rollouts)
14. [Phase 9: Gateway API and Envoy Gateway](#14-phase-9-gateway-api-and-envoy-gateway)
15. [Phase 10: Istio](#15-phase-10-istio)
16. [Phase 11: Security and supply-chain](#16-phase-11-security-and-supply-chain)
17. [Phase 12: Observability](#17-phase-12-observability)
18. [Phase 13: Chaos and reliability](#18-phase-13-chaos-and-reliability)
19. [Complete rebuild sequence](#19-complete-rebuild-sequence)
20. [Validation checklist](#20-validation-checklist)
21. [Troubleshooting guide](#21-troubleshooting-guide)
22. [Teardown and cost control](#22-teardown-and-cost-control)
23. [Study exercises and interview preparation](#23-study-exercises-and-interview-preparation)

---

## 1. What this project teaches

This repository is a platform engineering laboratory, not only an application deployment.

You will learn to separate responsibilities:

- **Infrastructure:** Terraform creates the AWS network, cluster, IAM, and registry.
- **Image delivery:** Jenkins builds, scans, signs, and publishes application images.
- **Deployment:** Argo CD compares Git with the live Kubernetes state and reconciles differences.
- **Progressive delivery:** Argo Rollouts controls canary promotion and rollback.
- **North-south networking:** Envoy Gateway and Gateway API accept external traffic.
- **East-west networking:** Istio manages workload identity and service-to-service policy.
- **Security:** Trivy, TruffleHog, Syft, Cosign, and Kyverno protect different parts of the software supply chain.
- **Observability:** Prometheus, Grafana, OpenTelemetry, Loki, and Tempo expose system behavior.
- **Reliability:** Chaos Mesh introduces controlled failures and postmortems document recovery.

### The core engineering loop

```text
Observe
  -> Diagnose
  -> Change source of truth
  -> Reconcile automatically
  -> Test
  -> Measure
  -> Document
```

A useful rule is: if a change can be repeated, automate it or version it. If it changes an AWS resource or Kubernetes resource, define it in IaC or GitOps. If it is an operational fact, document it in a runbook or ADR.

---

## 2. The learning model

### Repetition pass 1: Make it work

Your first pass should focus only on correctness:

1. Understand the requested change.
2. Read the relevant folder README.
3. Inspect the existing manifest or module.
4. Apply it.
5. Run a positive test.
6. Record the exact commands and outputs.

### Repetition pass 2: Understand why

Explain each choice:

- Why private worker subnets?
- Why separate bootstrap and environment Terraform state?
- Why CI updates Git instead of applying Kubernetes directly?
- Why Gateway API and Istio have separate roles?
- Why image signing is checked only after key and verification are configured?

Use the ADRs in `docs/decisions/` for architectural context.

### Repetition pass 3: Break it safely

Run one controlled failure at a time:

- Delete a pod.
- Scale workers incorrectly.
- Change a Helm image tag to a missing image.
- Stop an Argo CD sync.
- Apply a network route mistake.
- Block image pulling with a wrong repository URI.
- Remove a readiness probe.
- Apply a Kyverno policy unexpectedly.

For each failure, record:

- Hypothesis
- Before state
- Change made
- Expected result
- Actual result
- Evidence
- Root cause
- Remediation
- Prevention

### Repetition pass 4: Teach it

After each domain, write the explanation in your own words. Do not proceed to the next domain until you can answer:

- What problem does this technology solve?
- What problem does it deliberately not solve?
- What is its source of truth?
- How do you verify it is working?
- How does it fail?
- How do you rollback?

---

## 3. Prerequisites

### Required knowledge

Start with these concepts before using the project:

- Linux shell basics: directories, pipes, environment variables, text editing
- Git: clone, branch, commit, pull, push, conflict resolution
- YAML and JSON
- Docker: images, containers, Dockerfiles, registries
- Networking: CIDR, DNS, route tables, NAT, load balancers
- Kubernetes: pods, services, deployments, namespaces, labels, RBAC
- AWS basics: IAM, S3, EC2, VPC, ECR, and EKS

You do not need to understand every advanced concept before the first pass. Learn concepts in the order below and build evidence after each phase.

### Required tools

```bash
aws --version
terraform version
kubectl version --client
helm version
docker version
git --version
```

Recommended tools:

```bash
cosign version
trivy --version
syft --version
trufflehog --version
yq --version
```

### AWS requirements

You need:

- A working AWS account and region.
- Permissions to create VPC, IAM, EC2, EKS, and ECR resources.
- A usable Terraform S3 remote-state bucket.
- Valid AWS credentials, not expired environment variables.
- A stable egress CIDR for public EKS API access, or private/VPN access.

Verify credentials:

```bash
aws sts get-caller-identity
aws configure get region
```

For this deployed lab, the account and region are:

- Account: `413816840702`
- Region: `ap-south-1`
- Cluster: `cnpe-dev-eks`
- ECR repository: `413816840702.dkr.ecr.ap-south-1.amazonaws.com/cloud-native-platform/sample-app`

Values are examples for this environment. When creating your own project, replace every account ID, cluster name, bucket name, repository URL, domain, and CIDR.

### AWS credentials troubleshooting

If `aws sts get-caller-identity` reports `ExpiredToken`, `ExpiredTokenException`, or `InvalidClientTokenId`:

1. Check shell environment variables:

```bash
env | grep '^AWS_' | sed 's/=.*$/=<set>/'
```

2. Remove stale overrides only in the current shell:

```bash
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
```

3. Confirm the credentials file profile:

```bash
aws configure list
aws sts get-caller-identity
```

4. Refresh temporary credentials or use a valid AWS profile.

Never commit AWS credentials into Git or copy secret values into documentation.

---

## 4. Architecture

### Logical request path

```text
Developer
  -> GitHub
  -> Jenkins CI
  -> Security scans, SBOM, signing
  -> Amazon ECR

GitHub
  -> Argo CD
  -> Helm
  -> Argo Rollouts
  -> Kubernetes Services

Client
  -> AWS Load Balancer
  -> Envoy Gateway
  -> Gateway API HTTPRoute
  -> sample application

Application
  -> OpenTelemetry Collector
  -> Tempo for traces
  -> Loki for logs
  -> Prometheus for metrics
  -> Grafana for visualization

Chaos Mesh
  -> controlled Kubernetes failure
  -> observe recovery
  -> postmortem
```

### Trust boundaries

- AWS IAM controls cloud resources and ECR access.
- EKS access entries and Kubernetes RBAC control cluster administration.
- Jenkins credentials can push and sign artifacts; isolate its agent.
- GitHub write access can change the live desired state.
- Argo CD is a high-trust Kubernetes reconciler.
- Kyverno admission decisions are only meaningful after the expected policy and signing key are installed.
- DNS and certificates form the external trust boundary.

### State boundaries

- Terraform state records infrastructure state.
- Git records desired application and platform state.
- Kubernetes stores current runtime state and controller status.
- Metrics and logs may be ephemeral unless external storage is configured.

Do not confuse these sources of truth. If Git says a value is desired but Kubernetes reports another value, inspect the Argo CD sync and controller status.

---

## 5. Repository navigation

| Folder | Purpose | Primary internal guide |
|---|---|---|
| `application/` | FastAPI service and container image | No dedicated README yet; use Dockerfile and this guide |
| `docs/` | Architecture, implementation, troubleshooting, and ADRs | [`docs/architecture.md`](docs/architecture.md), [`docs/implementation-guide.md`](docs/implementation-guide.md), [`docs/troubleshooting.md`](docs/troubleshooting.md) |
| `gitops/` | Argo CD bootstrap and platform app-of-apps | [`gitops/bootstrap/README.md`](gitops/bootstrap/README.md) |
| `helm/` | Application Helm chart | `helm/sample-app/Chart.yaml` and templates |
| `jenkins/` | Jenkins pipeline and setup notes | [`jenkins/README.md`](jenkins/README.md) |
| `networking/` | Gateway API and Istio resources | [`networking/README.md`](networking/README.md) |
| `observability/` | Prometheus, Grafana, Loki, Tempo, and OTel notes | [`observability/README.md`](observability/README.md) |
| `reliability/` | Chaos experiments and postmortems | [`reliability/README.md`](reliability/README.md) |
| `revision-notes/` | Ordered study notes and interview exercises | [`revision-notes/README.md`](revision-notes/README.md) |
| `scripts/` | Validation and EKS connection helpers | This guide and script comments |
| `security/` | Kyverno and software supply-chain setup | [`security/README.md`](security/README.md) |
| `terraform/` | AWS infrastructure and modules | [`terraform/bootstrap/README.md`](terraform/bootstrap/README.md) |

Architecture decisions:

- [`docs/decisions/0001-cloud-and-cluster.md`](docs/decisions/0001-cloud-and-cluster.md)
- [`docs/decisions/0002-gitops-controller.md`](docs/decisions/0002-gitops-controller.md)
- [`docs/decisions/0003-gateway-and-service-mesh.md`](docs/decisions/0003-gateway-and-service-mesh.md)
- [`docs/decisions/0004-state-separation.md`](docs/decisions/0004-state-separation.md)

Detailed topic revision notes:

- [`revision-notes/01-terraform-bootstrap.md`](revision-notes/01-terraform-bootstrap.md)
- [`revision-notes/02-terraform-vpc.md`](revision-notes/02-terraform-vpc.md)
- [`revision-notes/03-eks-and-ecr.md`](revision-notes/03-eks-and-ecr.md)
- [`revision-notes/04-jenkins-ci.md`](revision-notes/04-jenkins-ci.md)
- [`revision-notes/05-argocd-gitops.md`](revision-notes/05-argocd-gitops.md)
- [`revision-notes/06-gateway-api-and-rollouts.md`](revision-notes/06-gateway-api-and-rollouts.md)
- [`revision-notes/07-security-supply-chain.md`](revision-notes/07-security-supply-chain.md)
- [`revision-notes/08-observability.md`](revision-notes/08-observability.md)
- [`revision-notes/09-reliability-and-chaos.md`](revision-notes/09-reliability-and-chaos.md)

---

## 6. Phase 1: Application

### Folder: `application/`

The FastAPI application exposes:

- `/` for a demonstration response
- `/healthz` for liveness
- `/readyz` for readiness

Study the following files:

- `application/app/main.py`
- `application/requirements.txt`
- `application/Dockerfile`
- `application/.dockerignore`

### Run concepts

A health endpoint must answer the question:

- **Liveness:** Is the process alive enough to continue running?
- **Readiness:** Is the process ready to receive traffic?

Do not make readiness depend on everything external in the first implementation. If a database is unavailable, readiness may correctly fail, but a liveness probe should normally not kill the process for an expected downstream outage.

### OpenTelemetry concept

The application has OpenTelemetry dependencies and can export OTLP data to a collector. An instrumented HTTP request creates spans. The collector receives spans and exports them to Tempo. Installation of the collector alone does not guarantee application telemetry; the application must emit it.

### Local application test

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r application/requirements.txt
cd application
uvicorn app.main:app --host 127.0.0.1 --port 8000
```

From another terminal:

```bash
curl http://127.0.0.1:8000/
curl http://127.0.0.1:8000/healthz
curl http://127.0.0.1:8000/readyz
```

Stop the server with `Ctrl+C` and leave the virtual environment with `deactivate`.

### Docker build test

```bash
docker build -t sample-app:lab application/
docker run --rm -p 8000:8000 sample-app:lab
curl http://127.0.0.1:8000/healthz
```

Stop and remove containers as needed:

```bash
docker ps
docker stop <container-id>
```

### Dockerfile concepts

- `FROM` chooses the base image.
- `WORKDIR` sets the working directory.
- `COPY` transfers files into the image.
- `RUN` executes build-time commands.
- `USER` changes runtime identity.
- `EXPOSE` is documentation for a port; it does not publish it.
- `CMD` defines the default process.

The Dockerfile is configured for a non-root user and an immutable read-only root filesystem in the Kubernetes manifest. Use `.dockerignore` to avoid sending unnecessary files to Docker.

### Common application failures

| Symptom | Check |
|---|---|
| Import error | Python module path and requirements |
| Container exits immediately | `docker logs <container>` and `CMD` |
| Health endpoint fails | Port, process, and probe path |
| Read-only filesystem issue | Application or dependencies writing to `/app` |
| OTLP export failures | Collector Service DNS and port 4317 |

### Evidence for this phase

Capture:

- Local endpoint responses
- Docker image ID
- Docker container running status
- Application logs
- Explanation of liveness versus readiness

---

## 7. Phase 2: Terraform bootstrap

### Folder: `terraform/bootstrap/`

The bootstrap state bucket is intentionally separate from application environment state.

Purpose:

- Store Terraform state remotely in S3.
- Prevent accidental public access.
- Enable object versioning.
- Encrypt objects.
- Document HTTPS-only access.

Read the setup guide:

- [`terraform/bootstrap/README.md`](terraform/bootstrap/README.md)

### Why remote state is important

Without remote state, infrastructure state exists only on one workstation. That makes team use, reproducibility, and recovery difficult.

Terraform state contains resource IDs and potentially sensitive values. It must not be stored in Git or public objects.

### Before creating or reusing the bucket

```bash
aws sts get-caller-identity
aws s3api head-bucket --bucket <your-unique-state-bucket>
aws s3api get-bucket-versioning --bucket <your-unique-state-bucket>
```

Unique bucket names are required in AWS. Do not assume that a bucket name documented by one account will be available in another account.

### Bootstrap commands

```bash
cd terraform/bootstrap
terraform fmt -recursive
terraform init -backend-config=backend.hcl
terraform validate
terraform plan
terraform apply
terraform output
```

Use `terraform show` to inspect the state and `terraform state list` to confirm resources.

### State key separation

Never point the dev environment at the bootstrap state key.

Example:

- Bootstrap key: `bootstrap/terraform.tfstate`
- Dev environment key: `dev/terraform.tfstate`

This prevents environment resources and backend infrastructure from being managed in the same Terraform state.

### Deletion warning

Do not destroy the bootstrap state bucket as part of normal environment teardown. First confirm whether the bucket is shared and whether state or backups require retention.

---

## 8. Phase 3: AWS VPC

### Folder: `terraform/modules/vpc/`

The VPC module creates:

- VPC
- Two public subnets
- Two private subnets
- Internet Gateway
- NAT Gateway or gateways
- Public and private route tables
- Route table associations
- Elastic IP for NAT

### Why worker nodes should be private

Private worker nodes do not receive public addresses. They can reach AWS APIs and registries through NAT egress, while inbound exposure is handled by explicit load balancers or gateways.

This is a useful baseline, but private nodes still need:

- NAT for external package and image access
- Correct route tables
- Correct IAM permissions
- DNS and network policy configuration

### Address planning

The lab uses:

- VPC: `10.0.0.0/16`
- Public subnets: `10.0.1.0/24` and `10.0.2.0/24`
- Private subnets: `10.0.11.0/24` and `10.0.12.0/24`

The second private CIDR in this guide should be used exactly as configured by the project. Verify `terraform/environments/dev/terraform.tfvars` before applying.

### Terraform validation

```bash
cd terraform/environments/dev
terraform init -backend-config=backend.hcl
terraform validate
terraform plan -var-file=terraform.tfvars -out=dev.tfplan
terraform show dev.tfplan
```

Review before apply:

- Region
- Availability zones
- Subnet CIDRs
- NAT count
- Cluster endpoint CIDR
- Instance type
- Desired/min/max node counts
- ECR repository name

### AWS verification

```bash
aws ec2 describe-vpcs
aws ec2 describe-subnets
aws ec2 describe-route-tables
aws ec2 describe-nat-gateways
```

Use tags and VPC IDs to filter resources; do not assume the first result belongs to this project.

### Common VPC failures

| Symptom | Likely cause |
|---|---|
| Nodes cannot pull images | Private route/NAT or DNS issue |
| Nodes are in one AZ | Incorrect subnet or availability-zone input |
| NAT costs are high | NAT provisioned per AZ or left running |
| Load balancer missing | Subnet tags or AWS load balancer configuration |
| IP conflict | Overlapping CIDRs |

---

## 9. Phase 4: Amazon EKS and ECR

### Folder: `terraform/modules/eks/` and `terraform/modules/ecr/`

The module creates:

- EKS cluster
- Cluster IAM role
- Managed node IAM role
- Managed node group
- ECR repository
- ECR lifecycle policy

### EKS API access

The cluster has public and private API endpoint access. The public endpoint CIDR must be restricted to a trusted workstation, VPN, office, or bastion CIDR.

Do not leave `0.0.0.0/0` in a repeated environment that matters.

Configure the setting in the dev environment:

```hcl
public_access_cidrs = ["<your-public-ip>/32"]
```

### EKS access entries

Modern EKS access entries control which IAM principals can authenticate. The cluster creator receives bootstrap admin permissions, but every additional IAM user or role needs an access entry and access policy.

Example:

```bash
aws eks create-access-entry \
  --cluster-name cnpe-dev-eks \
  --region ap-south-1 \
  --principal-arn arn:aws:iam::<account-id>:user/<username> \
  --type STANDARD

aws eks associate-access-policy \
  --cluster-name cnpe-dev-eks \
  --region ap-south-1 \
  --principal-arn arn:aws:iam::<account-id>:user/<username> \
  --policy-arn arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy \
  --access-scope type=cluster
```

For repeated practice, prefer a dedicated platform-engineering IAM role or SSO role rather than a personal administrator user.

### Connect to the cluster

```bash
aws eks update-kubeconfig --region ap-south-1 --name cnpe-dev-eks
kubectl config current-context
kubectl get nodes -o wide
kubectl get pods -A
```

### ECR

The repository stores immutable application images.

Login:

```bash
aws ecr get-login-password --region ap-south-1 \
  | docker login --username AWS --password-stdin \
    <account-id>.dkr.ecr.ap-south-1.amazonaws.com
```

Build and push:

```bash
TAG="lab-$(date +%Y%m%d%H%M%S)"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=$(aws configure get region)
IMAGE="$ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com/cloud-native-platform/sample-app:$TAG"

docker build -t sample-app:"$TAG" application/
docker tag sample-app:"$TAG" "$IMAGE"
docker push "$IMAGE"
```

Verify:

```bash
aws ecr describe-images \
  --repository-name cloud-native-platform/sample-app \
  --region ap-south-1
```

### Common EKS failures

| Symptom | Check |
|---|---|
| Unauthorized | EKS access entry and IAM identity |
| Token expired | AWS credentials |
| Node cannot join | IAM role and subnet routing |
| ImagePullBackOff | ECR URI, tag, IAM, DNS/NAT |
| Pending pods | CPU/memory, scheduler, taints |
| CrashLoopBackOff | Container logs and readiness/liveness |

Study [`revision-notes/03-eks-and-ecr.md`](revision-notes/03-eks-and-ecr.md) before rebuilding this phase.

---

## 10. Phase 5: Jenkins CI

### Folder: `jenkins/`

Jenkins is the continuous integration control plane. It builds and validates the application and publishes artifacts.

Read:

- [`jenkins/README.md`](jenkins/README.md)
- [`jenkins/Jenkinsfile`](jenkins/Jenkinsfile)

### CI responsibilities

1. Checkout source.
2. Scan Git history for secrets.
3. Scan the source filesystem.
4. Build the Docker image.
5. Push the image to ECR.
6. Scan the built image.
7. Generate an SBOM.
8. Sign the immutable image digest.
9. Push a Git commit changing the Helm image tag.

### Separation of CI and CD

Jenkins should not directly run `kubectl apply` for normal application delivery.

Instead:

- Jenkins publishes an artifact.
- Jenkins updates a GitOps value.
- Argo CD reconciles the cluster.

This creates an auditable deployment path with Git history.

### Jenkins credentials

Create only the credentials required by the pipeline:

- AWS credentials for ECR operations
- AWS account ID
- Cosign private key
- Cosign password
- Git write credential

Use short-lived AWS federation where possible. Do not place access keys in Jenkinsfiles or Git.

### Reproducibility

Pin:

- Base image digest
- Scanner image versions or digests
- Jenkins plugin versions
- Helm chart versions
- Trivy, Syft, and Cosign tools

Floating `latest` tags demonstrate the concept but reduce reproducibility.

### Minimum Jenkins agent tools

- Docker daemon access
- AWS CLI v2
- Git
- Cosign
- A text-processing tool such as `sed`

Review [`revision-notes/04-jenkins-ci.md`](revision-notes/04-jenkins-ci.md).

---

## 11. Phase 6: Helm packaging

### Folder: `helm/sample-app/`

Helm turns a set of Kubernetes templates and values into a release.

Study:

- `Chart.yaml`
- `values.yaml`
- `templates/_helpers.tpl`
- `templates/service.yaml`
- `templates/canary-service.yaml`
- `templates/rollout.yaml`

### Chart concepts

- `Chart.yaml`: chart metadata
- `values.yaml`: default configuration
- `templates/`: Kubernetes manifests using Go templates
- `.Values`: values available to templates
- `include`: reusable named templates

### Render and lint

```bash
helm lint helm/sample-app
helm template sample-app helm/sample-app --namespace sample-app
helm template sample-app helm/sample-app --namespace sample-app \
  --set image.tag=lab-test > /tmp/sample-app.yaml
```

Install manually for learning only:

```bash
helm upgrade --install sample-app helm/sample-app \
  --namespace sample-app \
  --create-namespace \
  --wait
```

In the intended design, Argo CD performs the delivery so that Git remains the source of truth.

### Rollout services

A canary rollout commonly uses:

- A stable service
- A canary service
- ReplicaSets representing old and new versions
- A rollout controller to change traffic or scale states

Verify the chart names after rendering:

```bash
helm template sample-app helm/sample-app --namespace sample-app | grep -n 'name:'
```

### Common Helm failures

- Missing closing braces or template syntax
- Incorrect `.Values` key
- Service port differs from container port
- Chart output contains placeholder values
- Namespace does not exist
- Argo CD and Helm disagree about ownership

Do not mix direct `helm install` and Argo CD reconciliation without planning ownership. It may appear to work and then behave inconsistently.

---

## 12. Phase 7: Argo CD and GitOps

### Folders: `gitops/`

Argo CD watches Git repositories and reconciles Kubernetes resources.

Study:

- [`gitops/bootstrap/README.md`](gitops/bootstrap/README.md)
- `gitops/bootstrap/argocd-values.yaml`
- `gitops/root-app.yaml`
- `gitops/platform/`

### Bootstrap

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

Verify:

```bash
kubectl get pods -n argocd
kubectl get applications -n argocd
helm list -n argocd
```

### Access Argo CD

Retrieve the initial lab password:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -d && echo
```

Port-forward:

```bash
kubectl -n argocd port-forward svc/argocd-server 8080:443
```

Open `http://localhost:8080` and change the initial password.

### App-of-apps pattern

The root application tracks `gitops/platform/`. Each YAML file in that directory can create a child `Application`.

Apply the root:

```bash
kubectl apply --validate=false -f gitops/root-app.yaml
kubectl get applications -n argocd
```

### Sync states

- **Synced:** Live resources match the Git revision.
- **OutOfSync:** Difference exists between desired and live state.
- **Healthy:** Argo CD recognizes the resource as healthy.
- **Progressing:** Workloads are still converging.
- **Degraded:** Resources exist but are unhealthy.
- **Missing:** Resources do not exist or have not been reconciled.

### Argo CD troubleshooting

```bash
kubectl get applications -n argocd
kubectl describe application <app-name> -n argocd
kubectl get pods -n argocd
kubectl logs -n argocd deploy/argocd-repo-server
kubectl logs -n argocd deploy/argocd-server
```

If an application repeatedly fails:

1. Confirm the repository URL is correct.
2. Confirm the branch exists.
3. Confirm the path exists.
4. Confirm chart versions exist.
5. Inspect operation messages in Argo CD.
6. Test the manifest or Helm chart locally.
7. Resolve CRD and namespace dependencies before retrying.

Review [`revision-notes/05-argocd-gitops.md`](revision-notes/05-argocd-gitops.md).

---

## 13. Phase 8: Argo Rollouts

### Application: `gitops/platform/20-argo-rollouts.yaml`

Argo Rollouts adds the `Rollout` custom resource and controller.

Verify:

```bash
kubectl get crd rollouts.argoproj.io
kubectl get pods -n argo-rollouts
kubectl get rollout -A
```

### Canary concept

A canary deployment initially sends a small percentage of traffic or creates a small set of the new version before full promotion.

The lab canary steps include:

- 20 percent weight
- 60-second pause
- 50 percent weight
- 120-second pause
- 100 percent weight

This repository uses a rollout resource for workload progression. Verify your stable/canary Services and Gateway routing if traffic splitting is added.

### Rollout troubleshooting

```bash
kubectl get rollout -n sample-app
kubectl describe rollout sample-app-sample-app -n sample-app
kubectl get replicaset -n sample-app
kubectl get pods -n sample-app
kubectl get events -n sample-app --sort-by=.lastTimestamp
```

Common causes of `0 available replicas`:

- Pod denied by Pod Security admission
- Invalid image
- Readiness probe failure
- Missing ServiceAccount or RBAC
- Missing cluster DNS or registry access
- Rollouts controller is unavailable

Review [`revision-notes/06-gateway-api-and-rollouts.md`](revision-notes/06-gateway-api-and-rollouts.md).

---

## 14. Phase 9: Gateway API and Envoy Gateway

### Folder: `networking/`

Read [`networking/README.md`](networking/README.md).

Gateway API separates configuration into:

- `GatewayClass`: implementation selection
- `Gateway`: listener and network exposure
- `HTTPRoute`: application routing

Envoy Gateway implements these resources and creates a load balancer Service according to its chart and AWS configuration.

### Install CRDs

```bash
kubectl apply --server-side --force-conflicts -f \
  https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.4.0/standard-install.yaml
kubectl get crd | grep gateway.networking.k8s.io
```

### Install Envoy Gateway through Argo CD

```bash
kubectl get applications -n argocd envoy-gateway
kubectl get gatewayclass,gateway,httproute -A
kubectl get pods -n envoy-gateway-system
kubectl get svc -n envoy-gateway-system
```

Apply standalone resources if needed:

```bash
kubectl apply -f networking/gatewayclass.yaml
kubectl apply -f networking/gateway.yaml
kubectl apply -f networking/httproute.yaml
```

### Gateway troubleshooting

```bash
kubectl describe gateway public-gateway -n envoy-gateway-system
kubectl describe httproute sample-app -n sample-app
kubectl get gatewayclass
kubectl get svc -A
kubectl get events -A --sort-by=.lastTimestamp
```

Before external testing:

1. Confirm the Gateway is Accepted.
2. Confirm the HTTPRoute is Accepted.
3. Confirm the backend Service and endpoints exist.
4. Confirm DNS points to the load balancer address.
5. Confirm the hostname matches the route.
6. Add TLS before exposing production traffic.

The current hostname `sample.example.com` is a placeholder and must be replaced by a real controlled DNS name.

---

## 15. Phase 10: Istio

### Folder: `gitops/platform/80-istio.yaml` and `networking/istio.yaml`

Istio is installed for east-west service mesh learning. It can provide:

- Sidecar or ambient data-plane models
- Mutual TLS
- Workload identity
- Authorization policy
- Traffic policy
- Telemetry

In this lab, Istio base and istiod are installed through Argo CD.

Verify:

```bash
kubectl get pods -n istio-system
kubectl get crd | grep istio.io
kubectl get peerauthentication -A
kubectl get pods -n sample-app --show-labels
```

### Pod Security warning

Istio legacy sidecar injection injects an init container that requires capabilities such as `NET_ADMIN` and `NET_RAW`. Those capabilities conflict with Kubernetes `restricted` Pod Security policy.

The current lab disables namespace injection and uses `baseline` enforcement for `sample-app`, allowing the application to run while preserving controlled pod security. Enable injection only after designing a compatible policy or moving to a supported mesh mode.

Do not simply set the namespace to privileged. Treat that as a temporary exception and document its risk.

### Istio troubleshooting

- Confirm istiod is running.
- Confirm CRDs are installed.
- Confirm namespace policy matches the mesh mode.
- Confirm injected pods have an Istio sidecar, if sidecar injection is enabled.
- Inspect proxy configuration and authorization policy.
- Separate north-south Envoy Gateway issues from east-west mesh issues.

---

## 16. Phase 11: Security and supply-chain

### Folder: `security/`

Read [`security/README.md`](security/README.md).

Security spans several stages:

| Tool | Function |
|---|---|
| TruffleHog | Finds secrets in Git history |
| Trivy | Scans source and container vulnerabilities |
| Syft | Generates an SBOM |
| Cosign | Signs and verifies image digests |
| Kyverno | Enforces or audits Kubernetes admission rules |

### Cosign

Generate a lab key pair on a trusted workstation:

```bash
cosign generate-key-pair
```

This creates a private key and public key. Store only the private key in Jenkins credentials. Add the public key to `security/kyverno/verify-signed-images.yaml`.

Never commit private keys or passwords.

### Kyverno

The policy currently exists as an enforcement example. Do not enforce it until:

- Kyverno CRDs and controllers are healthy
- The real public key is configured
- Signed test images are available
- Unsigned test behavior is understood
- ECR referrer/signature behavior is validated

Start in Audit mode:

1. Apply the policy.
2. Observe policy reports.
3. Test signed images.
4. Test unsigned images.
5. Switch to Enforce after validation.

### Kyverno CRD size warning

Large Kyverno CRDs can exceed Kubernetes client-side annotation limits in Argo CD. The application uses server-side apply. If Argo CD still reports annotation size errors:

- Use server-side apply
- Remove partial CRDs
- Remove orphaned cluster roles and bindings
- Install Kyverno cleanly
- Recreate the Argo CD application

### Supply-chain evidence

Archive:

- Vulnerability reports
- SBOM SPDX file
- Signed digest
- Public key fingerprint
- Policy reports
- Jenkins build logs

Review [`revision-notes/07-security-supply-chain.md`](revision-notes/07-security-supply-chain.md).

---

## 17. Phase 12: Observability

### Folder: `observability/`

Read [`observability/README.md`](observability/README.md).

Components:

- Prometheus: metrics
- Grafana: dashboards and visualization
- OpenTelemetry Collector: telemetry ingestion
- Loki: logs
- Tempo: traces

Platform Helm definitions are in `gitops/platform/40-observability.yaml` and `gitops/platform/50-otel-collector.yaml`.

### Metrics

Prometheus stores time-series measurements. Useful service metrics include:

- Request count
- Request latency
- Error rate
- CPU
- Memory
- Pod restarts
- Node resource pressure

### Logs

The collector can receive logs, but logs must be emitted to it or collected by a logging agent. Installing Loki alone does not log every container.

### Traces

The FastAPI service includes OpenTelemetry SDK and exporter settings. Verify OTLP connectivity:

```bash
kubectl get svc -n observability
kubectl get pods -n observability
kubectl logs -n observability deployment/otel-collector-opentelemetry-collector
```

Expected service name: `sample-api`.

### Grafana access

```bash
kubectl -n observability port-forward svc/monitoring-grafana 3000:80
```

Open `http://localhost:3000`. Get the initial password using the chart-defined secret or Argo CD values before reconfiguring it.

### Storage warning

The lab Loki and Tempo configurations use ephemeral storage. Restarting or replacing pods can lose telemetry history. Add persistent volumes or object storage for a durable environment.

Review [`revision-notes/08-observability.md`](revision-notes/08-observability.md).

---

## 18. Phase 13: Chaos and reliability

### Folder: `reliability/`

Read:

- [`reliability/README.md`](reliability/README.md)
- [`reliability/postmortem-template.md`](reliability/postmortem-template.md)

Chaos Mesh is installed through `gitops/platform/60-chaos-mesh.yaml`.

### Safe chaos workflow

1. Run only in a disposable environment.
2. Define the hypothesis.
3. Confirm monitoring is working.
4. Confirm rollback is ready.
5. Limit the target selector.
6. Use a short duration.
7. Observe metrics and pod recovery.
8. Stop the experiment.
9. Record a postmortem.

### Experiment example

```bash
kubectl apply -f reliability/chaos/pod-kill.yaml
kubectl get podchaos -n sample-app
kubectl get pods -n sample-app -w
kubectl delete -f reliability/chaos/pod-kill.yaml
```

Before applying, inspect the `PodChaos` schema for the installed Chaos Mesh version. The included scheduled example is not a safe default for production.

### Postmortem template

Document:

- Summary
- Impact
- Timeline
- Detection
- Hypothesis
- Observed behavior
- Root cause
- Recovery
- Preventive actions
- Follow-up owners
- Follow-up dates

Review [`revision-notes/09-reliability-and-chaos.md`](revision-notes/09-reliability-and-chaos.md).

---

## 19. Complete rebuild sequence

Use this sequence for a fresh account or environment:

```text
1. Configure AWS credentials.
2. Choose a unique S3 state bucket.
3. Bootstrap remote state.
4. Define VPC and CIDRs.
5. Define trusted EKS API CIDRs.
6. Apply Terraform dev environment.
7. Configure kubeconfig.
8. Verify nodes and system pods.
9. Configure ECR image URI.
10. Build and push a test image.
11. Install Argo CD.
12. Update GitHub repository URLs.
13. Apply the root app.
14. Verify Gateway API CRDs.
15. Install Envoy Gateway.
16. Install Argo Rollouts.
17. Install Istio base and istiod.
18. Install Kyverno in Audit mode.
19. Install observability components.
20. Configure OTel application export.
21. Install Chaos Mesh.
22. Deploy the sample application.
23. Test health and traffic.
24. Run one chaos exercise.
25. Document the evidence.
26. Tear down or keep only required resources.
```

### Terraform apply sequence

```bash
cd terraform/environments/dev
terraform fmt -recursive
terraform init -backend-config=backend.hcl -reconfigure
terraform validate
terraform plan -var-file=terraform.tfvars -out=dev.tfplan
terraform show dev.tfplan
terraform apply dev.tfplan
terraform output
```

Only apply after reviewing region, CIDRs, node size, NAT count, API CIDR, and monthly cost.

### Kubernetes connection

```bash
aws eks update-kubeconfig --region ap-south-1 --name cnpe-dev-eks
kubectl get nodes -o wide
kubectl get pods -A
```

If unauthorized, verify the caller identity and EKS access entry:

```bash
aws sts get-caller-identity
aws eks list-access-entries --cluster-name cnpe-dev-eks --region ap-south-1
```

---

## 20. Validation checklist

### AWS

- [ ] `aws sts get-caller-identity` succeeds
- [ ] VPC exists
- [ ] Public and private subnets exist
- [ ] NAT exists where needed
- [ ] EKS cluster is ACTIVE
- [ ] Both managed nodes are Ready
- [ ] ECR repository exists
- [ ] Terraform state exists in the correct S3 key

### Kubernetes

- [ ] System pods are Running or Completed
- [ ] Namespaces exist
- [ ] Pod Security labels are intentional
- [ ] Argo CD pods are Running
- [ ] Platform Applications show synchronized state
- [ ] Rollouts CRD exists
- [ ] Rollout is Healthy
- [ ] Sample pods are Running and Ready

### Application

- [ ] `/` returns data
- [ ] `/healthz` returns `{"status":"ok"}`
- [ ] `/readyz` returns readiness
- [ ] Image URI is the real ECR URI
- [ ] Image tag exists in ECR
- [ ] Pod uses the expected image

### GitOps

- [ ] Repository URL is real
- [ ] Branch is `main` or the intended branch
- [ ] Platform root is Synced
- [ ] Platform child Applications converge
- [ ] No manual drift is hidden

### Networking

- [ ] Gateway API CRDs exist
- [ ] GatewayClass exists
- [ ] Gateway is Accepted
- [ ] HTTPRoute is Accepted
- [ ] Backend Service and endpoints exist
- [ ] DNS and TLS are configured for real exposure

### Security

- [ ] Jenkins credentials are scoped
- [ ] Secret scanner reports reviewed
- [ ] Vulnerability threshold is documented
- [ ] SBOM is archived
- [ ] Signing key is protected
- [ ] Public key is configured correctly
- [ ] Kyverno starts before enforcement

### Observability

- [ ] Prometheus targets exist
- [ ] Grafana opens
- [ ] OTel Collector is Running
- [ ] Application emits traces
- [ ] Loki receives logs
- [ ] Tempo stores traces
- [ ] Storage is durable or lab-only storage is documented

### Reliability

- [ ] Hypothesis documented
- [ ] Alerting evidence available
- [ ] Pod recovery observed
- [ ] Stop procedure tested
- [ ] Postmortem completed

---

## 21. Troubleshooting guide

Start every diagnosis with the same sequence:

```bash
kubectl get nodes
kubectl get pods -A
kubectl get events -A --sort-by=.lastTimestamp
kubectl get all -A
```

Then narrow to the failing namespace:

```bash
kubectl get all -n <namespace>
kubectl describe pod <pod> -n <namespace>
kubectl logs <pod> -n <namespace> --all-containers
kubectl get events -n <namespace> --sort-by=.lastTimestamp
```

### AWS credentials expired

Symptoms:

- `ExpiredToken`
- `ExpiredTokenException`
- EKS update-kubeconfig fails

Actions:

```bash
env | grep '^AWS_'
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
aws sts get-caller-identity
aws eks update-kubeconfig --region ap-south-1 --name cnpe-dev-eks
```

### EKS Unauthorized

Symptoms:

- `kubectl` returns `Unauthorized`

Actions:

```bash
aws sts get-caller-identity
aws eks list-access-entries --cluster-name cnpe-dev-eks --region ap-south-1
```

Create or associate the access entry for the IAM principal.

### Pod blocked by Pod Security

Symptoms:

- `violates Pod Security`
- `unrestricted capabilities`
- `runAsNonRoot` rejected

Actions:

1. Inspect namespace labels.
2. Inspect the pod's security contexts.
3. Inspect Istio or other injected init containers.
4. Change namespace policy, workload security context, or mesh configuration deliberately.
5. Never use `privileged` only to make the error disappear.

### ImagePullBackOff

```bash
kubectl describe pod <pod> -n <namespace>
aws ecr describe-images --repository-name cloud-native-platform/sample-app
```

Check:

- Repository URI
- Tag
- Region
- ECR permissions
- NAT/DNS
- Node IAM permissions

### CrashLoopBackOff

```bash
kubectl logs <pod> -n <namespace>
kubectl logs <pod> -n <namespace> --previous
kubectl describe pod <pod> -n <namespace>
```

Check application startup, environment variables, ports, filesystems, probes, and resource limits.

### Argo CD OutOfSync or Missing

```bash
kubectl get application <name> -n argocd
kubectl describe application <name> -n argocd
```

Check:

- Git URL
- Branch or revision
- Path
- Chart version
- CRD availability
- Namespace
- Server-side apply
- Resource ownership

### Argo Rollout unavailable

```bash
kubectl get crd rollouts.argoproj.io
kubectl get pods -n argo-rollouts
kubectl get rollout -A
kubectl describe rollout <name> -n <namespace>
```

Check Pod Security, image, readiness probes, controller health, and Services.

### Kyverno not starting

Check for orphaned CRDs, cluster roles, and cluster role bindings:

```bash
kubectl get crd | grep -E 'kyverno.io|wgpolicyk8s.io'
kubectl get clusterrole,clusterrolebinding | grep kyverno
kubectl logs -n kyverno deploy/kyverno-admission-controller
```

Remove partial resources before a clean Helm reinstall. Back up policy definitions and understand CRD ownership before deletion.

### Gateway API CRDs missing

Install the standard CRDs and verify:

```bash
kubectl get crd | grep gateway.networking.k8s.io
kubectl get gatewayclass,gateway,httproute -A
```

### Helm download timeout

Symptoms:

- GitHub release asset request times out
- Chart repository update succeeds but asset download fails

Retry the repository update and Helm install. Check DNS, proxy, firewall, and temporary network connectivity.

### Observability no traces

Check:

- Application OTLP SDK
- Collector endpoint and port
- Collector pod and Service
- Tempo endpoint
- OTLP protocol mismatch
- Application pod network connectivity
- Trace export interval and shutdown behavior

---

## 22. Teardown and cost control

### Before teardown

1. Export evidence and logs required for study.
2. Record final application and architecture status.
3. Save postmortem and experiment notes.
4. Confirm which resources are shared.
5. Confirm that ECR images and state are no longer required.

### Terraform destroy

```bash
cd terraform/environments/dev
terraform plan -destroy -var-file=terraform.tfvars -out=destroy.tfplan
terraform show destroy.tfplan
terraform apply destroy.tfplan
```

Do not destroy the bootstrap state bucket with the dev environment.

### Check for leftovers

```bash
aws elbv2 describe-load-balancers
aws ec2 describe-volumes
aws ecr describe-repositories
aws s3 ls
```

Delete only resources you own or that are explicitly part of this lab.

### Common residual costs

- NAT Gateway
- Elastic IP
- EKS cluster
- EC2 nodes
- Load balancers
- EBS volumes
- CloudWatch logs
- S3 storage
- Kubernetes-created AWS resources

### Cost control

- Use one NAT Gateway for a lab.
- Stop or destroy temporary infrastructure.
- Use small node types.
- Reduce node count.
- Limit Loki and Tempo retention.
- Remove load balancers after testing.
- Delete unused ECR images.
- Destroy the entire environment after each learning cycle if cost is more important than uptime.

---

## 23. Study exercises and interview preparation

### Exercise 1: VPC from memory

Without reading the guide:

1. Draw two public and two private subnets.
2. Draw an Internet Gateway and NAT Gateway.
3. Explain public and private route tables.
4. Explain how workers reach the internet.

### Exercise 2: EKS access

1. Explain the difference between IAM authentication and Kubernetes RBAC.
2. Explain how an EKS access entry works.
3. Test an unauthorized principal.
4. Grant the least privilege needed.

### Exercise 3: CI/CD separation

1. Explain what Jenkins owns.
2. Explain what Argo CD owns.
3. Explain why Jenkins should update Git instead of directly applying manifests.
4. Define a rollback procedure.

### Exercise 4: Canary delivery

1. Explain stable and canary Services.
2. Explain each rollout step.
3. Explain promotion, pause, and rollback.
4. Perform a failed image rollout and restore the known tag.

### Exercise 5: Gateway API and Istio

1. Explain the north-south and east-west distinction.
2. Explain why Gateway API does not replace a service mesh.
3. Explain where TLS ends.
4. Explain mTLS and workload identity.

### Exercise 6: Supply-chain security

1. Explain the difference between scan and signature verification.
2. Explain why SBOM is not the same as vulnerability scanning.
3. Explain why public-key verification belongs in admission control.
4. Explain why private signing keys must not be in Git.

### Exercise 7: Observability

1. Explain metrics, logs, and traces.
2. Explain the difference between a collector and a data store.
3. Explain why no telemetry appears without application instrumentation or collection.
4. Correlate a failed request across the three signals.

### Exercise 8: Reliability

1. Define a failure hypothesis.
2. Run a pod-kill experiment.
3. Observe recovery.
4. Explain the root cause and preventive action.
5. Write a postmortem.

### Practice interview questions

- Why is Terraform state remote but separate by environment and bootstrap?
- Why should worker nodes be private?
- How does EKS authenticate IAM identities?
- What is the difference between CI and GitOps CD?
- Why is Git a source of truth rather than Jenkins state?
- What is the difference between a Deployment and an Argo Rollout?
- What does Gateway API solve for Kubernetes ingress?
- Why separate Envoy Gateway and Istio?
- What is mTLS?
- What is an image digest versus an image tag?
- Why scan source, images, and dependencies separately?
- What does Kyverno verify at admission time?
- What is the difference between Prometheus, Loki, and Tempo?
- What happens if Loki storage is ephemeral?
- How do you safely run chaos experiments?
- How do you perform rollback for each layer?

### Completion definition

The project is complete when you can:

- Explain every architecture decision
- Recreate it without copying commands mechanically
- Demonstrate rollback
- Diagnose a failure from evidence
- Show a postmortem
- Prove that Git remains the desired state
- Prove that security policies are tested before enforcement
- Explain teardown and cost ownership

---

## Final study reminder

Build it. Break it. Debug it. Document it.

The goal is not to memorize Kubernetes YAML. The goal is to understand which source of truth owns each change and how to prove that the system works at runtime.
