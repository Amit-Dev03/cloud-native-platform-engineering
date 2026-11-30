# 5. Helm, Argo CD, and Argo Rollouts

## Purpose

Separate application packaging, Git-driven desired state, and runtime rollout progression.

```mermaid
flowchart LR
    Git[Git repository] --> Chart[Helm chart]
    Chart --> Argo[Argo CD]
    Argo --> Rollout[Argo Rollout CR]
    Rollout --> RS[ReplicaSets]
    RS --> Pods[GKE pods]
    Argo -->|health and sync| Git
```

## Helm

Chart structure:

- `Chart.yaml`: metadata
- `values.yaml`: defaults
- `templates/`: Kubernetes resources
- `_helpers.tpl`: reusable names

Render:

```bash
helm lint helm/sample-app
helm template sample-app helm/sample-app --namespace sample-app
```

Set an Artifact Registry image:

```bash
helm template sample-app helm/sample-app --namespace sample-app \
  --set image.repository=asia-south1-docker.pkg.dev/<project-id>/cnpe-lab/sample-app \
  --set image.tag=<tag>
```

## Argo CD

Install:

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

Apply app-of-apps:

```bash
kubectl apply -f gitops/root-app.yaml
kubectl get applications -n argocd
```

Status meanings:

- Synced: live matches Git
- OutOfSync: difference exists
- Healthy: resource is healthy
- Progressing: convergence continues
- Degraded: unhealthy resource
- Missing: desired resource absent

## Argo CD troubleshooting

```bash
kubectl get applications -n argocd
kubectl describe application <name> -n argocd
kubectl logs -n argocd deploy/argocd-repo-server
kubectl logs -n argocd deploy/argocd-server
```

Check:

- Repository URL
- Branch and commit
- Helm path
- Chart version
- Namespace
- CRDs
- Server-side apply
- Resource ownership

## Argo Rollouts

Install:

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

Canary sequence:

- Create a new version.
- Route a small percentage or scale a small set.
- Pause for observation.
- Increase to 50 percent.
- Pause again.
- Promote to 100 percent or roll back.

## Troubleshooting

| Symptom | Check |
|---|---|
| Rollout has zero pods | Pod Security, image, readiness, RBAC |
| ImagePullBackOff | Registry URI, IAM, tag, NAT |
| Argo application stuck | Operation message and controller logs |
| Helm ownership conflict | Direct Helm versus Argo ownership |
| Rollout CRD missing | Argo Rollouts installation |
| Readiness never passes | Probe path, port, startup dependencies |

**Detailed source:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)
