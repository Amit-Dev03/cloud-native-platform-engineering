# 03 — EKS and ECR revision guide

## Objective
Understand managed Kubernetes control plane, node IAM, managed node groups, and image registry.

## EKS roles
Cluster role is assumed by `eks.amazonaws.com`. Node role is assumed by EC2 worker nodes. Node role policies allow worker registration, VPC CNI actions, and ECR image pulls. In a hardened production design, move CNI permissions to a dedicated IRSA or EKS Pod Identity role rather than broad node role permissions.

## Network
The cluster and managed node group use private subnet IDs. This project enables public and private API endpoint access for convenience; restrict public CIDRs to trusted egress ranges before apply.

## ECR
Repository uses immutable tags, scan-on-push, encryption, and lifecycle retention. CI should use unique commit-based tags rather than `latest`.

## Validate
```bash
aws eks describe-cluster --name cnpe-dev-eks --region ap-south-1
kubectl get nodes -o wide
aws ecr describe-repositories --region ap-south-1
```

## Questions
- What runs in the EKS control plane versus worker nodes?
- Why separate cluster and node IAM roles?
- How does a node pull an image from ECR?
- Why immutable image tags?
