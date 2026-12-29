# 37-tracing - Distributed tracing (Jaeger and OpenTelemetry)

Follow one request on its way through the platform: from the ingress
gateway, through each sidecar, into each Java service.

The words:
  trace       the whole journey of one request. It has a trace ID.
  span        one step of the journey (one service handling the request).
              Each span has a span ID and knows its parent span.
  propagation passing the trace ID on with every outgoing call, in the HTTP
              header "traceparent" (the W3C Trace Context standard).
  sampling    recording only a share of all requests, to save resources.

Who creates spans here:
  - The Istio sidecars and the gateway (enable-istio-tracing). They see
    every request, but cannot know which outgoing call belongs to which
    incoming request - only the application knows that.
  - The Java applications (configure-java-tracing), through the
    OpenTelemetry Java agent that the OpenTelemetry Operator injects. The
    agent passes the trace headers on, which joins the sidecar spans of
    several services into ONE trace.

All spans are sent to Jaeger (OTLP, port 4317 or 4318), where you can
search and read them (port-forward-jaeger).

The demonstration Jaeger keeps traces in memory only. It is a teaching
tool, not a production tracing backend.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `install-jaeger` | Install Jaeger (version 2, all-in-one, traces kept in memory) for the tracing demonstration. | Yes | `./install-jaeger.sh --dry-run` |
| `uninstall-jaeger` | Remove Jaeger (all stored traces are lost). | Yes (asks first) | `./uninstall-jaeger.sh --dry-run` |
| `get-jaeger-status` | Show the state of Jaeger - pods, Service ports and whether the mesh is configured to send traces to it. | No | `./get-jaeger-status.sh ` |
| `port-forward-jaeger` | Forward a local port to the Jaeger user interface (for your eyes only). | No | `./port-forward-jaeger.sh ` |
| `install-opentelemetry` | Install the OpenTelemetry Operator, which can add the OpenTelemetry Java agent to pods without changing their image. | Yes | `./install-opentelemetry.sh --dry-run` |
| `uninstall-opentelemetry` | Remove the OpenTelemetry Operator (pods keep an already injected agent until they restart). | Yes (asks first) | `./uninstall-opentelemetry.sh --dry-run` |
| `get-opentelemetry-status` | Show the state of the OpenTelemetry Operator and list the Instrumentation objects and the workloads that use them. | No | `./get-opentelemetry-status.sh ` |
| `enable-istio-tracing` | Tell the Istio sidecars (of one namespace, or the whole mesh) to record traces and send them to the tracing backend. | Yes | `./enable-istio-tracing.sh --namespace demo --dry-run` |
| `disable-istio-tracing` | Stop the Istio sidecars (of one namespace, or the whole mesh) from recording traces - removes the Telemetry object that enable-istio-tracing made. | Yes | `./disable-istio-tracing.sh --namespace demo --dry-run` |
| `configure-java-tracing` | Switch tracing on (or off) for a Java Deployment by letting the OpenTelemetry Operator inject the Java agent. | Yes | `./configure-java-tracing.sh --namespace demo --deployment java-api-server --dry-run` |
| `check-distributed-tracing` | Check the whole tracing chain - backend, mesh configuration, application agents - and show which services have delivered traces. | No | `./check-distributed-tracing.sh ` |

More: [docs/29-Kiali-and-Tracing.md](../../docs/29-Kiali-and-Tracing.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://www.jaegertracing.io/docs/latest/>
- <https://opentelemetry.io/docs/platforms/kubernetes/operator/automatic/>
- <https://istio.io/latest/docs/tasks/observability/distributed-tracing/opentelemetry/>
- <https://www.w3.org/TR/trace-context/>
