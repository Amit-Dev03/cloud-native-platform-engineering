# Envoy Gateway and Gateway API

This layer implements north-south ingress. It is deliberately separate from Istio east-west service-mesh concerns.

1. Envoy Gateway controller watches GatewayClass/Gateway/HTTPRoute resources.
2. GatewayClass selects the Envoy Gateway controller.
3. Gateway defines a listener.
4. HTTPRoute attaches to that listener and routes requests to the sample Service.

Apply the three YAML files only after the Envoy Gateway controller is healthy:

```bash
kubectl apply -f networking/gatewayclass.yaml
kubectl apply -f networking/gateway.yaml
kubectl apply -f networking/httproute.yaml
kubectl get gatewayclass,gateway,httproute -A
```

The hostname `sample.example.com` is a placeholder. Set it to a DNS name you control. Inspect the Gateway status and Envoy Service to discover the AWS load balancer address; then create the DNS record.

The current sample is HTTP-only. Add a certificate and HTTPS listener before exposing real workloads. For AWS load balancer provisioning, confirm the Envoy Gateway Service type and AWS load-balancer controller behavior for the selected Envoy Gateway release. Do not assume that the EKS cluster automatically creates an internet-facing load balancer for every Service.
