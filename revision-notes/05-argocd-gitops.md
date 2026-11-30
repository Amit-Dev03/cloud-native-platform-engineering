# 05 — Argo CD GitOps revision guide

## Reconciliation
Git is the desired-state source. Argo CD compares the desired manifests with live Kubernetes objects and reports OutOfSync/Healthy status. Automated sync can apply changes; self-heal repairs drift; prune deletes resources removed from Git.

## App-of-apps
`root-app.yaml` points to `gitops/platform/`, which contains child Applications for controllers and workloads.

## Ownership
Argo CD owns Kubernetes add-on and app resources. Terraform owns AWS infrastructure. Do not manage the same object through both.

## Validate
```bash
kubectl get applications -n argocd
kubectl describe application sample-app -n argocd
```

## Questions
- What is reconciliation?
- What is the difference between sync status and health status?
- Why use app-of-apps?
- How do you prevent two controllers owning the same resource?
