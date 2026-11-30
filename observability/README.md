# Observability

- Prometheus scrapes cluster and application metrics.
- Grafana provides dashboards and alert exploration.
- OpenTelemetry Collector accepts OTLP traces/logs.
- Tempo stores traces.
- Loki stores logs.

The Helm releases in `gitops/platform/40-observability.yaml` are a starting lab configuration. They use ephemeral filesystem storage for Loki/Tempo and are not durable. Configure S3/object storage, retention, authentication, TLS, resource limits, and backups before production use.

The sample FastAPI service does not yet emit OTLP spans or structured logs. Add OpenTelemetry SDK instrumentation as a follow-up exercise; installing a collector alone does not automatically create application traces.
