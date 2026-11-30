from fastapi import FastAPI
from datetime import datetime, timezone
import os
import socket

from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter
from opentelemetry.instrumentation.fastapi import FastAPIInstrumentor
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor

app = FastAPI(title="Cloud Native Platform Sample API", version="1.0.0")

resource = Resource.create({
    "service.name": "sample-api",
    "service.namespace": "cloud-native-platform",
    "deployment.environment": os.getenv("APP_ENV", "dev"),
})
provider = TracerProvider(resource=resource)
otlp_endpoint = os.getenv("OTEL_EXPORTER_OTLP_ENDPOINT", "http://otel-collector:4317")
provider.add_span_processor(BatchSpanProcessor(OTLPSpanExporter(endpoint=otlp_endpoint, insecure=True)))
trace.set_tracer_provider(provider)
FastAPIInstrumentor.instrument_app(app)

@app.get("/")
def root():
    return {
        "service": "sample-api",
        "message": "Cloud Native Platform Engineering demo",
        "hostname": socket.gethostname(),
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "environment": os.getenv("APP_ENV", "dev"),
    }

@app.get("/healthz")
def healthz():
    return {"status": "ok"}

@app.get("/readyz")
def readyz():
    return {"status": "ready"}
