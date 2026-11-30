# 8. Observability and Reliability

## Purpose

Correlate metrics, logs, traces, recovery, and controlled failure across the GKE platform.

```mermaid
flowchart TD
    App[Application] -->|OTLP traces| OTel[OpenTelemetry Collector]
    App -->|logs| Loki[Loki]
    App -->|metrics| Prometheus[Prometheus]

    OTel --> Tempo[Tempo]
    Prometheus --> Grafana[Grafana]
    Loki --> Grafana
    Tempo --> Grafana

    Chaos[Chaos Mesh] --> App
    App --> Recovery[Pod and rollout recovery]
    Recovery --> Postmortem[Postmortem]
```

## Metrics

Prometheus collects time-series data:

- Request count
- Request latency
- Error rate
- Pod CPU and memory
- Pod restarts
- GKE node pressure
- Rollout status

For GKE-managed Prometheus, align metric names and Kubernetes labels with dashboards and alerts.

## Logs

Loki stores and queries logs. Application logs must be emitted or collected.

Options:

- Loki with Cloud Storage backend
- GKE log collection into Cloud Logging
- OpenTelemetry logs pipeline

Log fields should support correlation:

- Cluster
- Namespace
- Pod
- Container
- Trace ID
- Span ID
- Request ID
- Environment

## Traces

The application emits OTLP data to:

```text
http://otel-collector-opentelemetry-collector.observability.svc.cluster.local:4317
```

Verify:

```bash
kubectl get pods -n observability
kubectl get svc -n observability
kubectl logs -n observability deployment/otel-collector-opentelemetry-collector
```

Tempo stores traces in the lab. Cloud Trace or Cloud Storage-backed Tempo can be used for production durability.

## Grafana

```bash
kubectl port-forward -n observability svc/monitoring-grafana 3000:80
```

Open `http://localhost:3000`.

Create data sources for Prometheus, Loki, and Tempo. Configure dashboards and alerts with an owner and runbook.

## Reliability workflow

1. Define a hypothesis.
2. Verify monitoring.
3. Confirm rollback.
4. Select a narrow target.
5. Run a short experiment.
6. Observe recovery.
7. Stop the experiment.
8. Complete a postmortem.

## PodChaos example

```bash
kubectl apply -f reliability/chaos/pod-kill.yaml
kubectl get podchaos -n sample-app
kubectl get pods -n sample-app -w
kubectl delete -f reliability/chaos/pod-kill.yaml
```

Do not apply an unattended recurring scheduler in production.

## GCP managed alternatives

| Lab component | GCP alternative |
|---|---|
| Prometheus storage | Managed Prometheus |
| Log storage | Cloud Logging |
| Trace storage | Cloud Trace |
| Metrics visualization | Cloud Monitoring and Grafana |
| Alerting | Alertmanager or Cloud Monitoring |

## Troubleshooting

| Symptom | Check |
|---|---|
| No metrics | Prometheus targets and pod annotations |
| No logs | Log emitter or collection agent |
| No traces | OTLP endpoint, SDK, protocol, Tempo exporter |
| Dashboards empty | Data source and labels |
| Pods do not recover | Readiness probes, controller, replica count |
| Cloud Trace missing data | Trace exporter, IAM, sampling |

**Detailed source:** [`00-Detailed-Reference.md`](00-Detailed-Reference.md)
