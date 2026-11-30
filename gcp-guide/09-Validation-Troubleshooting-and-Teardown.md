# 9. Validation, Troubleshooting, and Teardown

## Purpose

Prove the GCP platform is healthy, diagnose failures from evidence, and remove every project-owned resource deliberately.

```mermaid
flowchart LR
    State[Terraform state] --> Plan[Review plan]
    Plan --> Infra[GCP infrastructure]
    Infra --> GKE[GKE workload]
    GKE --> Pod[Application pod]
    Pod --> Health[Health endpoint]
    Health --> Gateway[Gateway route]
    Gateway --> Chaos[Chaos test]
    Chaos --> Evidence[Postmortem and proof]
    Evidence --> Destroy[Cost-aware teardown]
```

## Identity and project validation

```bash
gcloud auth list
gcloud config get-value project
gcloud projects describe <project-id>
gcloud services list --enabled
```

## Infrastructure validation

```bash
terraform -chdir=terraform/environments/dev validate
terraform -chdir=terraform/environments/dev state list

gcloud compute networks subnets list --project <project-id>
gcloud compute routers nats list --router=<router-name> --router-region=<region>
gcloud container clusters list --project <project-id>
gcloud artifacts repositories list --location=<region>
```

## Kubernetes validation

```bash
kubectl get nodes -o wide
kubectl get pods -A
kubectl get all -A
kubectl get crd
```

Use namespace checks:

```bash
kubectl get all -n <namespace>
kubectl describe pod <pod> -n <namespace>
kubectl logs <pod> -n <namespace> --all-containers
kubectl get events -n <namespace> --sort-by=.lastTimestamp
```

## Application validation

```bash
kubectl -n sample-app run health-check \
  --rm -i --restart=Never \
  --image=curlimages/curl:8.12.1 \
  -- curl -sS http://sample-app-sample-app.sample-app.svc.cluster.local:8000/healthz
```

Expected:

```json
{"status":"ok"}
```

For real external traffic:

- Verify Gateway Accepted.
- Verify HTTPRoute Accepted.
- Verify backend endpoints.
- Verify DNS.
- Verify HTTPS certificate.
- Test from outside the cluster.

## Platform status matrix

| Component | Synced or Running | Healthy or Ready |
|---|---|---|
| GKE nodes | Running | Ready |
| Argo CD | Running | Ready |
| Argo Rollouts | Running | Available |
| Envoy Gateway | Running | Gateway Accepted |
| Istio | Running | istiod Ready |
| Kyverno | Running | Admission Ready |
| Prometheus | Running | Targets available |
| Grafana | Running | Dashboards open |
| Loki | Running | Ingesting logs |
| Tempo | Running | Receiving traces |
| Chaos Mesh | Running | CRDs and daemon ready |

## Common troubleshooting

### ADC or project failure

```bash
gcloud auth login
gcloud auth application-default login
gcloud config set project <project-id>
gcloud auth application-default print-access-token >/dev/null
```

### GKE access

```bash
gcloud container clusters get-credentials <cluster> --region <region>
kubectl auth can-i get pods -A
```

Check GCP IAM, GKE credentials, and Kubernetes RBAC separately.

### Private cluster unreachable

Check:

- Master authorized networks
- VPN or Cloud Interconnect
- IAP or bastion
- Private endpoint setting
- Firewall routes

### Pod Security failure

```bash
kubectl get namespace <namespace> --show-labels
kubectl describe pod <pod> -n <namespace>
```

Check sidecars, init containers, capabilities, `runAsNonRoot`, and seccomp.

### Artifact Registry pull failure

Check:

- Project ID
- Region
- Repository
- Image tag
- Digest
- GKE Workload Identity or node access
- IAM role
- Private Google access

### Argo CD failure

Check repository URL, revision, path, Helm chart, namespace, CRDs, server-side apply, and ownership.

### Kyverno startup failure

Check orphaned CRDs, ClusterRoles, ClusterRoleBindings, admission controller, reports controller, and policy namespace matches.

## GCP teardown

Before destroying:

- Export Terraform state and evidence.
- Save logs, SBOMs, reports, and postmortems.
- Delete lab DNS records.
- Confirm no shared project resources exist.
- Review load balancers, certificates, disks, addresses, and NAT.

Destroy Terraform environment:

```bash
cd terraform/environments/dev
terraform plan -destroy -var-file=terraform.tfvars -out=destroy.tfplan
terraform show destroy.tfplan
terraform apply destroy.tfplan
```

Then sweep project-owned GCP resources:

```bash
gcloud compute forwarding-rules list
gcloud compute addresses list
gcloud compute backend-services list
gcloud compute health-checks list
gcloud compute disks list
gcloud compute ssl-certificates list
gcloud compute instance-groups list
gcloud container clusters list
gcloud artifacts repositories list
```

Delete only the resources owned by this lab.

## State and project removal

Do not delete the bootstrap state bucket before all dependent environments and state are removed.

Delete an intentionally obsolete state bucket:

```bash
gsutil rb -r "gs://<project-id>-tfstate"
```

This permanently removes state and versioned objects.

## Cost watch

- GKE control plane
- Compute Engine nodes
- Persistent disks
- Cloud NAT
- External addresses
- Load balancers
- Artifact Registry storage
- Cloud Logging and Monitoring
- Cloud Trace
- Cloud Storage
- Network egress

If the project contains no shared production resources, project deletion may be the safest complete teardown. Never delete a shared project.

**Detailed source:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)
