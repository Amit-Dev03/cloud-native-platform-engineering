# 08 — Observability revision guide

## Three signals
Metrics quantify behavior over time. Logs record discrete events. Traces connect work across service boundaries.

## Components
Prometheus scrapes metrics; Grafana visualizes; OTel Collector receives/processes/exports telemetry; Loki stores logs; Tempo stores traces.

## Critical distinction
Installing an OTel Collector does not instrument an application. The app must emit OTLP telemetry or an agent/auto-instrumentation mechanism must produce it. The sample app currently exposes health endpoints but does not emit traces.

## Lab storage
The included Loki/Tempo config is ephemeral. Production needs durable object storage, retention, auth, TLS, and backups.

## Questions
- When would you use metrics versus logs versus traces?
- What is cardinality?
- Why centralize telemetry through a collector?
- What is trace context propagation?
