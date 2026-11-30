# 6. Gateway API, Envoy Gateway, and Istio

## Purpose

Separate north-south external traffic from east-west service-to-service identity and policy.

```mermaid
flowchart LR
    Client[Internet client] --> LB[Google load balancer]
    LB --> Envoy[Envoy Gateway]
    Envoy --> Gateway[Gateway API listener]
    Gateway --> Route[HTTPRoute]
    Route --> Service[Kubernetes Service]
    Service --> App[Application pod]

    App <-->|mTLS and policy| App2[Another service]
    App2 --> Istio[Istiod control plane]
```

## Responsibility split

| Domain | Technology | Responsibility |
|---|---|---|
| North-south | Gateway API + Envoy Gateway | External listener, route, TLS |
| East-west | Istio | Service identity, mTLS, authorization |
| Pod routing | Kubernetes Services | Stable cluster DNS and endpoints |

## Gateway API CRDs

```bash
kubectl apply --server-side --force-conflicts -f \
  https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.4.0/standard-install.yaml

kubectl get crd | grep gateway.networking.k8s.io
kubectl get gatewayclass
```

Apply Envoy Gateway resources:

```bash
kubectl apply -f networking/gatewayclass.yaml
kubectl apply -f networking/gateway.yaml
kubectl apply -f networking/httproute.yaml
```

Verify:

```bash
kubectl get gatewayclass,gateway,httproute -A
kubectl get pods -n envoy-gateway-system
kubectl get svc -n envoy-gateway-system
kubectl describe gateway public-gateway -n envoy-gateway-system
kubectl describe httproute sample-app -n sample-app
```

## Load balancing, DNS, and TLS

Before external testing:

- Gateway must be Accepted.
- HTTPRoute must be Accepted.
- Backend Service and endpoints must exist.
- Google load balancer or address must be allocated.
- Health-check firewall rules must allow traffic.
- DNS must point to the real address.
- TLS must terminate HTTPS for public exposure.

## Istio

Install base and istiod:

```bash
helm repo add istio https://istio-release.storage.googleapis.com/charts
helm repo update
kubectl create namespace istio-system
helm upgrade --install istio-base istio/base --namespace istio-system --version 1.28.0 --wait
helm upgrade --install istiod istio/istiod --namespace istio-system --version 1.28.0 --wait
```

Strict mTLS example:

```yaml
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata:
  name: default
  namespace: sample-app
spec:
  mtls:
    mode: STRICT
```

## Istio and Pod Security

Legacy sidecar injection can create privileged init containers. Verify compatibility with namespace Pod Security.

For a lab, choose intentionally:

- No injection plus baseline/restricted workload policy
- Compatible sidecar injection exception
- Ambient mode if supported and understood

Do not set privileged only to make the injection error disappear.

## Troubleshooting

| Symptom | Check |
|---|---|
| Gateway missing | CRDs, Envoy controller, namespace |
| 404 or hostname mismatch | HTTPRoute hostname and parent Gateway |
| No backend | Service name, port, endpoints |
| Load balancer pending | GKE permissions, address, quota, health checks |
| Certificate pending | DNS ownership, Google-managed certificate |
| mTLS failure | Sidecar, PeerAuthentication, authorization policy |

**Detailed source:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)
