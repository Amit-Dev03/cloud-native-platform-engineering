# Architecture and component responsibilities

## Control plane and delivery plane

**Infrastructure control plane:** Terraform creates VPC, routes, NAT, EKS control plane, managed node group, and ECR. The bootstrap state bucket is pre-existing and is not managed by the dev environment state.

**Software delivery control plane:** Jenkins builds, scans, signs, and publishes immutable image tags. It then updates the Helm values file. Argo CD observes Git and reconciles Kubernetes desired state.

**Runtime data plane:** EKS worker nodes run the application and platform controllers. Envoy Gateway accepts north-south traffic. Argo Rollouts controls canary progression. Kyverno evaluates admission policy. Prometheus/Grafana/Loki/Tempo/OTel support telemetry.

## Network topology

```text
Internet
   |
Internet Gateway
   |
Public subnets (2 AZs)
   |-- NAT Gateway (one by default; lab cost optimization)
   |-- Envoy Gateway's AWS-facing LoadBalancer (after service provisioning)
   |
Private subnets (2 AZs)
   |-- EKS managed worker nodes
   |-- application pods
   |-- platform controllers
   |
NAT egress to AWS APIs / registries / external endpoints
```

The EKS API endpoint is configured with public and private access in this lab, and the public endpoint CIDR is currently `0.0.0.0/0`. Restrict this to your workstation/office/VPN egress CIDR before creating the cluster. Keep worker nodes in private subnets.

## Request path

```text
Client -> AWS load balancer -> Envoy Gateway listener
       -> HTTPRoute -> Kubernetes Service
       -> selected sample-app pod (managed by Argo Rollouts)
```

## CI/CD path

```text
Git commit -> Jenkins -> source scan -> image build -> image scan
          -> SBOM -> ECR push -> Cosign signature
          -> GitOps values update -> Argo CD sync -> Rollout
```

## Trust boundaries

- AWS IAM governs infrastructure and ECR access.
- Kubernetes RBAC governs cluster API access.
- Jenkins credentials are privileged secrets; isolate the agent.
- Git write access can cause production changes; protect the branch.
- Kyverno admission policy is only meaningful after a real signing public key is configured and verified.
