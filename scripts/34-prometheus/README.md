# 34-prometheus - Prometheus monitoring

Install the Prometheus monitoring stack, ask it questions (PromQL) and check
that it really collects the metrics of Istio, the Java applications and
KEDA.

How the scripts reach Prometheus: through the Kubernetes API server (the
"service proxy"), so no port needs to be opened and your normal cluster
sign-in is used. You need the right to "get services/proxy" in the
monitoring namespace. If you forward the port yourself, pass
--prometheus-url http://localhost:9090 instead.

The most important rule of monitoring: NO DATA IS NOT GOOD NEWS. An empty
answer means "I cannot see", never "all is well". A metric can be missing
because nothing was scraped, a label is spelled differently, the exporter
is not installed, or no request has happened yet. Every check here
therefore fails or warns on missing data instead of passing.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `install-prometheus` | Install the Prometheus monitoring stack (Prometheus Operator, Prometheus, Alertmanager, kube-state-metrics, node exporter and Grafana) with the kube-prometheus-stack chart. | Yes | `./install-prometheus.sh --dry-run` |
| `uninstall-prometheus` | Remove the Prometheus monitoring stack (its stored metrics are lost; the CRDs and your monitors stay). | Yes (asks first) | `./uninstall-prometheus.sh --dry-run` |
| `install-monitoring-config` | Install the toolkit's monitoring rules - scrape configuration for Istio, Java, KEDA and Keycloak, alert rules and Grafana dashboards. | Yes | `./install-monitoring-config.sh --dry-run` |
| `uninstall-monitoring-config` | Remove the toolkit's monitoring rules (scrape configuration, alert rules and dashboards). | Yes (asks first) | `./uninstall-monitoring-config.sh --dry-run` |
| `get-prometheus-status` | Show a one-page health summary of Prometheus - pods, readiness, scrape targets and firing alerts. | No | `./get-prometheus-status.sh ` |
| `get-prometheus-pods` | List the pods of the monitoring stack with readiness, restarts and node. | No | `./get-prometheus-pods.sh ` |
| `get-prometheus-targets` | List what Prometheus scrapes - every target with its health and last error. | No | `./get-prometheus-targets.sh ` |
| `check-prometheus-targets` | Check that Prometheus has targets, that none is down, and that the monitors the toolkit expects are present. | No | `./check-prometheus-targets.sh ` |
| `get-prometheus-rules` | List the alerting and recording rules that Prometheus has loaded, with state and health. | No | `./get-prometheus-rules.sh ` |
| `get-prometheus-alerts` | List the alerts that are pending or firing right now. | No | `./get-prometheus-alerts.sh ` |
| `get-prometheus-metrics` | List the names of the metrics Prometheus knows, optionally only those that match a pattern. | No | `./get-prometheus-metrics.sh --match ^istio_` |
| `query-prometheus` | Run a PromQL query and show the current result - one row per series. | No | `./query-prometheus.sh --query up` |
| `query-prometheus-range` | Run a PromQL query over a period and show the values over time. | No | `./query-prometheus-range.sh --query 'sum(rate(istio_requests_total[5m]))' --since 1h --step 5m` |
| `export-prometheus-results` | Run a PromQL query (current value or a period) and save the result to a file. | No | `./export-prometheus-results.sh --query up --output-file ./output/up.csv` |
| `check-prometheus-scraping` | Check whether the pods of a namespace are scraped by Prometheus, and why not if they are missing. | No | `./check-prometheus-scraping.sh --namespace demo` |
| `check-java-metrics` | Check that the metrics of the Java (Spring Boot) applications in a namespace arrive in Prometheus. | No | `./check-java-metrics.sh --namespace demo` |
| `check-keda-metrics` | Check that KEDA's own metrics arrive in Prometheus and show scaler activity and errors. | No | `./check-keda-metrics.sh ` |
| `check-istio-metrics` | Check that Istio's traffic and control plane metrics arrive in Prometheus, and show mTLS share and error rate. | No | `./check-istio-metrics.sh ` |
| `create-service-monitor` | Create or update a ServiceMonitor - tell Prometheus to scrape the pods behind a Service. | Yes | `./create-service-monitor.sh --namespace demo --name grocery-api --label app.kubernetes.io/name=grocery-api --port http-management --path /actuator/prometheus --dry-run` |
| `check-service-monitors` | Check the ServiceMonitors of a namespace - does each one select a Service, and does that Service have the named port? | No | `./check-service-monitors.sh --namespace demo` |
| `port-forward-prometheus` | Forward a local port to the Prometheus user interface (for your eyes only). | No | `./port-forward-prometheus.sh ` |
| `get-service-monitors` | List ServiceMonitors - the rules that tell Prometheus which Services to scrape. | No | `./get-service-monitors.sh ` |
| `get-pod-monitors` | List PodMonitors - the rules that tell Prometheus which pods to scrape. | No | `./get-pod-monitors.sh ` |

More: [docs/27-Prometheus-Queries.md](../../docs/27-Prometheus-Queries.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://prometheus.io/docs/prometheus/latest/querying/basics/>
- <https://prometheus.io/docs/prometheus/latest/querying/api/>
- <https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack>
- <https://prometheus-operator.dev/docs/api-reference/api/>
- <https://istio.io/latest/docs/reference/config/metrics/>
