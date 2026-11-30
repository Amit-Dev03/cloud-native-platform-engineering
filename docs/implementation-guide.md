# Implementation guide

## 0. Inspect your AWS identity and existing bootstrap

```bash
aws sts get-caller-identity
aws s3api head-bucket --bucket cloud-native-platform-tfstate-413816840702-ap-south-1
aws s3api get-bucket-versioning --bucket cloud-native-platform-tfstate-413816840702-ap-south-1
aws s3 ls s3://cloud-native-platform-tfstate-413816840702-ap-south-1/bootstrap/
```

Confirm that bootstrap state exists before starting. Do not use the bootstrap state key for the dev environment.

## 1. Secure the EKS API endpoint

Edit `terraform/modules/eks/main.tf` before applying:
- Replace `0.0.0.0/0` in `public_access_cidrs` with your actual trusted public egress CIDR.
- If you cannot identify a stable CIDR, consider private-only endpoint access through VPN/bastion/SSM rather than exposing the API broadly.

## 2. Terraform

```bash
cd terraform/environments/dev
terraform fmt -recursive
terraform init -backend-config=backend.hcl
terraform validate
terraform plan -out=dev.tfplan
terraform show dev.tfplan
```

Review the plan carefully. Check the region, CIDRs, AZ names, node size, NAT count, endpoint exposure, IAM roles, and expected monthly spend. Only then:

```bash
terraform apply dev.tfplan
terraform output
```

The VPC module creates two public and two private subnets, an Internet Gateway, NAT Gateway(s), and route tables. The EKS module creates an EKS control plane and managed node group. ECR stores the application image.

## 3. Connect to EKS

```bash
aws eks update-kubeconfig --region ap-south-1 --name cnpe-dev-eks
kubectl get nodes -o wide
kubectl get pods -A
```

If the API is inaccessible, check your public egress CIDR, endpoint mode, IAM EKS access entry, security groups, and network path. The Terraform cluster creator gets bootstrap admin permissions; other users need explicit EKS access configuration.

## 4. Bootstrap Argo CD

Follow `gitops/bootstrap/README.md`. Update `gitops/root-app.yaml` and `gitops/platform/70-sample-app.yaml` with the actual Git repository URL. Apply the root application:

```bash
kubectl apply -f gitops/root-app.yaml
kubectl get applications -n argocd
```

Argo CD syncs platform components declared in `gitops/platform/`. Inspect each Application for sync and health status. Helm chart versions are pinned examples; confirm availability and compatibility before sync.

## 5. Configure the sample app image

After ECR exists, set the actual repository URI in `helm/sample-app/values.yaml`. Jenkins should publish a tag and update this file. For an initial manual test, build and push a test image, then set `image.tag` to the tag actually present in ECR.

## 6. Configure Envoy Gateway

Wait for the Envoy Gateway controller and Gateway API CRDs. Apply `networking/gatewayclass.yaml`, `networking/gateway.yaml`, and `networking/httproute.yaml`. Inspect:
```bash
kubectl get gatewayclass,gateway,httproute -A
kubectl get svc -n envoy-gateway-system
kubectl describe gateway public-gateway -n envoy-gateway-system
```
The example hostname is a placeholder. Set a real hostname and DNS record. Add TLS before exposing real traffic.

## 7. Jenkins CI

Install Jenkins on a dedicated host or cluster, install required plugins, add credentials listed in `jenkins/README.md`, and configure a Multibranch Pipeline pointing at this repository. Validate the AWS IAM permissions. The Jenkinsfile is a reference and needs testing against your Jenkins plugin versions and agent environment.

## 8. Security policy

Generate a Cosign key pair. Store the private key in Jenkins Credentials. Put the public key in `security/kyverno/verify-signed-images.yaml`. Start with Kyverno Audit mode in a test cluster, validate signed and unsigned image behavior, then switch to Enforce. Do not enable enforcement with the placeholder key.

## 9. Observability

Inspect Prometheus targets and Grafana data sources. The OpenTelemetry Collector is configured as a receiver/exporter example. Instrument the FastAPI application with OpenTelemetry SDK before expecting application traces. Loki and Tempo use ephemeral storage in this lab configuration; data will not survive pod replacement.

## 10. Reliability

Run Chaos Mesh only in a disposable environment. Use a one-shot PodChaos experiment, observe pod recovery and rollout behavior, and delete the experiment. Complete a postmortem even if the experiment is planned.

## 11. Cost-aware teardown

Before destroying:
```bash
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
```
Only after reviewing:
```bash
terraform apply destroy.tfplan
```
This destroys the dev resources tracked by this state. It must not destroy the separate bootstrap state bucket. Also remove leftover load balancers, EBS volumes, ECR images, and other resources only after checking ownership and retention requirements.
