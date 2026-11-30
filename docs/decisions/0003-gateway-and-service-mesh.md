# ADR 0003: Envoy Gateway and Istio traffic responsibilities

**Status:** Accepted

Envoy Gateway implements Kubernetes Gateway API for north-south traffic. Istio implements east-west service communication, workload identity, and mTLS for workloads in the sample namespace.

The responsibilities are intentionally separate: Envoy Gateway owns external HTTP routing, while Istio owns in-cluster service-to-service policy and encrypted communication.
