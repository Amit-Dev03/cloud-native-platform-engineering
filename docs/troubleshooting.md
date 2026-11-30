# Troubleshooting runbook

| Symptom | First checks | Likely area |
|---|---|---|
| Terraform backend init fails | bucket, key, region, IAM S3 permissions, lockfile permissions | S3 backend |
| Terraform plan wants to recreate VPC | CIDRs, AZs, subnet tags, provider lock file | Terraform drift / immutable attributes |
| EKS nodes do not join | node role attachments, private subnet NAT route, cluster security group | EKS / IAM / network |
| `kubectl` unauthorized | `aws sts get-caller-identity`, EKS access entry, kubeconfig context | IAM / EKS access |
| Argo CD app OutOfSync | repo URL, targetRevision, path, Helm chart repo/version | GitOps source |
| Envoy GatewayClass Accepted=False | controller logs, class controllerName, CRDs | Gateway API |
| HTTPRoute has no parent | Gateway listener allowedRoutes, namespace, parentRef | Gateway API attachment |
| Rollout stuck | rollout status, ReplicaSets, pod readiness, service selectors | Argo Rollouts |
| Kyverno rejects all pods | public key placeholder, image pattern, signature, policy reports | Supply-chain policy |
| No Prometheus metrics | ServiceMonitor labels, scrape target, pod endpoint | Prometheus |
| No traces in Tempo | app instrumentation, OTLP endpoint, collector pipeline | OpenTelemetry |
| Loki no logs | collector exporter and Loki endpoint / labels | Logging |
| Chaos experiment has no effect | CRD installed, selector labels, daemon privileges | Chaos Mesh |

Useful commands:
```bash
kubectl get events -A --sort-by=.lastTimestamp
kubectl get applications -n argocd
kubectl get pods -A -o wide
kubectl describe pod -n sample-app <pod>
kubectl logs -n envoy-gateway-system deploy/envoy-gateway
kubectl get policyreports -A
kubectl get prometheusrules,servicemonitors -A
```
