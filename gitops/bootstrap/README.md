# Argo CD bootstrap

Argo CD is installed once by an operator. After that, Argo CD manages the platform add-ons and application from Git.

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

Check the chart version against the Argo Helm repository before installation. The version is pinned as a starting point, not live-validated in this generated repository.

For initial access (lab only):
```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath='{.data.password}' | base64 -d; echo
kubectl -n argocd port-forward svc/argocd-server 8080:443
```

Open `https://localhost:8080`. Rotate the initial password and configure SSO/RBAC for a shared or production environment.

Update `repoURL` in `gitops/root-app.yaml` to the HTTPS or SSH URL of your own Git repository before applying it.
