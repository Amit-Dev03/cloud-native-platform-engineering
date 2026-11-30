# 3. GKE and Workload Identity

## Purpose

Create a private Kubernetes control plane and controlled workload identities.

```mermaid
flowchart LR
    IAM[Google IAM principal] -->|gcloud credentials| GKE[GKE API]
    GKE --> RBAC[Kubernetes RBAC]
    RBAC --> Pods[Application pods]
    GSA[Google Service Account] --> WI[Workload Identity binding]
    KSA[Kubernetes ServiceAccount] --> WI
    WI --> APIs[Google APIs]
```

## GKE design

- Regional cluster for control-plane availability.
- Private nodes.
- VPC-native networking.
- Pod and service secondary ranges.
- Master authorized networks.
- Workload Identity enabled.
- Secure boot and integrity monitoring.
- Auto-repair and controlled auto-upgrade.

Example private cluster concepts:

```hcl
private_cluster_config {
  enable_private_nodes    = true
  enable_private_endpoint = false
  master_ipv4_cidr_block  = "172.16.0.0/28"
}

workload_identity_config {
  workload_pool = "<project-id>.svc.id.goog"
}
```

Use `enable_private_endpoint = true` only when private network connectivity is guaranteed.

## Node pool

Choose a small standard machine for a lab, for example `e2-standard-4`. Document and review:

- Node count
- Machine type
- Disk size and type
- Auto-repair
- Auto-upgrade
- Kubernetes version
- Taints

## Connect

```bash
gcloud container clusters get-credentials <cluster-name> \
  --region <region> \
  --project <project-id>

kubectl config current-context
kubectl get nodes -o wide
kubectl get pods -A
```

For private clusters, use VPN, IAP, a bastion, or Cloud Interconnect.

## Workload Identity

Create a Google service account:

```bash
gcloud iam service-accounts create sample-app \
  --project <project-id>
```

Bind pod identity:

```bash
gcloud iam service-accounts add-iam-policy-binding \
  sample-app@<project-id>.iam.gserviceaccount.com \
  --role roles/iam.workloadIdentityUser \
  --member "serviceAccount:<project-id>.svc.id.goog[sample-app/sample-app]"
```

Annotate the Kubernetes ServiceAccount:

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: sample-app
  namespace: sample-app
  annotations:
    iam.gke.io/gcp-service-account: sample-app@<project-id>.iam.gserviceaccount.com
```

Grant the Google service account only the APIs and resources needed by the workload.

## Troubleshooting

| Symptom | Check |
|---|---|
| Unauthorized | GCP IAM, GKE credentials, Kubernetes RBAC |
| Private cluster unreachable | Master authorized networks, VPN, IAP |
| Pod cannot call Google API | Workload Identity binding and GSA IAM |
| Nodes cannot join | Subnet ranges, private cluster, IAM |
| Image pull fails | Registry IAM and private Google access |
| Pods pending | CPU, taints, node pool capacity |

## Proof of completion

- GKE cluster is Running.
- Nodes are private and Ready.
- VPC-native ranges are visible.
- Kubernetes access works.
- A pod ServiceAccount is bound to a dedicated Google account.

**Detailed source:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)
