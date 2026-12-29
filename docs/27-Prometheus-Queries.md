# Prometheus Queries

> Collect numbers from every part of the platform and ask questions about them - starting with the simplest: is it up?

This guide has 18 parts, always in the same order. New to the topic? Read parts 1 to 6. In a hurry? Go to part 10.

| | | |
|---|---|---|
| [1. What it is](#1-what-it-is) | [2. Why it matters](#2-why-it-matters) | [3. How it works](#3-how-it-works) |
| [4. Grocery store analogy](#4-grocery-store-analogy) | [5. School analogy](#5-school-analogy) | [6. Architecture diagram](#6-architecture-diagram) |
| [7. Prerequisites](#7-prerequisites) | [8. Installation steps](#8-installation-steps) | [9. Configuration](#9-configuration) |
| [10. Commands](#10-commands) | [11. Explanation of every command](#11-explanation-of-every-command) | [12. Expected output](#12-expected-output) |
| [13. Verification](#13-verification) | [14. Common mistakes](#14-common-mistakes) | [15. Troubleshooting](#15-troubleshooting) |
| [16. Security considerations](#16-security-considerations) | [17. Cleanup](#17-cleanup) | [18. Official links](#18-official-links) |

## 1. What it is

Prometheus collects **metrics**: numbers with a name and labels, read every few seconds from every pod that offers them. You ask questions in a small language called PromQL.

## 2. Why it matters

Logs tell you what happened in one place. Metrics tell you how the whole system is doing over time: how many requests, how many errors, how slow, how full. Most alerts and all autoscaling rules are built on them.

## 3. How it works

A **ServiceMonitor** tells Prometheus which Services to read. The Java applications offer their numbers at `/actuator/prometheus` on the management port. Istio, KEDA, Keycloak and Kubernetes itself offer theirs.

The full list of ready-made queries, each explained - what it measures, where the number comes from, what "no data" means - is in [prometheus/Prometheus-Queries-and-Troubleshooting.md](prometheus/Prometheus-Queries-and-Troubleshooting.md).

## 4. Grocery store analogy

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till.

## 5. School analogy

Prometheus is like the attendance register: every few seconds it writes down numbers about every class.

## 6. Architecture diagram

**Prometheus monitoring**

```mermaid
flowchart LR
  APP["Java applications /actuator/prometheus"] --> PROM["Prometheus"]
  ISTIO["Istio proxies"] --> PROM
  KSM["kube-state-metrics"] --> PROM
  NODE["node-exporter and kubelet"] --> PROM
  KEDA["KEDA"] --> PROM
  SM["ServiceMonitor and PodMonitor"] -. "what to scrape" .-> PROM
  PROM --> GRAF["Grafana dashboards"]
  PROM --> AL["Alert rules"]
  PROM --> Q["query-prometheus"]
  PROM --> KS["KEDA Prometheus scaler"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl`, `helm`; about 2 GB of free memory in the cluster for the monitoring stack.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Install: `install-prometheus` (with `--dry-run` first).
2. Add the toolkit's monitors, rules and dashboards: `install-monitoring-config`.
3. Check that targets are found: `check-prometheus-targets`.
4. Ask your first question: `query-prometheus` with `--query up`.
5. Check the applications: `check-java-metrics`, `check-istio-metrics`, `check-keda-metrics`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `MONITORING_NAMESPACE` | `monitoring` | Namespace of the monitoring stack. |
| `PROMETHEUS_SERVICE` | `prometheus-operated:9090` | Service name of Prometheus. |
| `PROMETHEUS_URL` | `(empty)` | Address used by query scripts; empty means port-forward to the Service. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Install the Prometheus monitoring stack (Prometheus Operator, Prometheus, Alertmanager, kube-state-metrics, node exporter and Grafana) with the kube-prometheus-stack chart | `./scripts/34-prometheus/install-prometheus.sh --dry-run` | `scripts\34-prometheus\install-prometheus.bat --dry-run` |
| Install the toolkit's monitoring rules - scrape configuration for Istio, Java, KEDA and Keycloak, alert rules and Grafana dashboards | `./scripts/34-prometheus/install-monitoring-config.sh --dry-run` | `scripts\34-prometheus\install-monitoring-config.bat --dry-run` |
| Show a one-page health summary of Prometheus - pods, readiness, scrape targets and firing alerts | `./scripts/34-prometheus/get-prometheus-status.sh` | `scripts\34-prometheus\get-prometheus-status.bat` |
| List what Prometheus scrapes - every target with its health and last error | `./scripts/34-prometheus/get-prometheus-targets.sh` | `scripts\34-prometheus\get-prometheus-targets.bat` |
| Check that Prometheus has targets, that none is down, and that the monitors the toolkit expects are present | `./scripts/34-prometheus/check-prometheus-targets.sh` | `scripts\34-prometheus\check-prometheus-targets.bat` |
| Run a PromQL query and show the current result - one row per series | `./scripts/34-prometheus/query-prometheus.sh --query up` | `scripts\34-prometheus\query-prometheus.bat --query up` |
| Run a PromQL query over a period and show the values over time | `./scripts/34-prometheus/query-prometheus-range.sh --query 'sum(rate(istio_requests_total[5m]))' --since 1h --step 5m` | `scripts\34-prometheus\query-prometheus-range.bat --query 'sum(rate(istio_requests_total[5m]))' --since 1h --step 5m` |
| Run a PromQL query (current value or a period) and save the result to a file | `./scripts/34-prometheus/export-prometheus-results.sh --query up --output-file ./output/up.csv` | `scripts\34-prometheus\export-prometheus-results.bat --query up --output-file .\output/up.csv` |
| List the alerts that are pending or firing right now | `./scripts/34-prometheus/get-prometheus-alerts.sh` | `scripts\34-prometheus\get-prometheus-alerts.bat` |
| Check that the metrics of the Java (Spring Boot) applications in a namespace arrive in Prometheus | `./scripts/34-prometheus/check-java-metrics.sh --namespace demo` | `scripts\34-prometheus\check-java-metrics.bat --namespace demo` |
| Check that Istio's traffic and control plane metrics arrive in Prometheus, and show mTLS share and error rate | `./scripts/34-prometheus/check-istio-metrics.sh` | `scripts\34-prometheus\check-istio-metrics.bat` |
| Create or update a ServiceMonitor - tell Prometheus to scrape the pods behind a Service | `./scripts/34-prometheus/create-service-monitor.sh --namespace demo --name grocery-api --label app.kubernetes.io/name=grocery-api --port http-management --path /actuator/prometheus --dry-run` | `scripts\34-prometheus\create-service-monitor.bat --namespace demo --name grocery-api --label app.kubernetes.io/name=grocery-api --port http-management --path /actuator/prometheus --dry-run` |

## 11. Explanation of every command

### `install-prometheus`

Install the Prometheus monitoring stack (Prometheus Operator, Prometheus, Alertmanager, kube-state-metrics, node exporter and Grafana) with the kube-prometheus-stack chart.

Prometheus is the store's stock-taker: every 30 seconds it walks past every shelf (every pod), reads the numbers on the labels (the metrics) and writes them into its book with the time. Grafana draws charts from the book; Alertmanager rings the bell.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm status <release> --namespace=<monitoring_namespace> --output=json`
  - `kubectl get customresourcedefinition prometheuses.monitoring.coreos.com -o name`
  - `kubectl create namespace <monitoring_namespace> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl get secret grafana-admin --namespace=<monitoring_namespace> -o name`
  - `helm upgrade --install <pinned prometheus chart from config/versions.yaml> --wait`
- **Another example:** `./scripts/34-prometheus/install-prometheus.sh`

### `install-monitoring-config`

Install the toolkit's monitoring rules - scrape configuration for Istio, Java, KEDA and Keycloak, alert rules and Grafana dashboards.

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. This script installs the pinned version of the Prometheus metrics with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition podmonitors.monitoring.coreos.com -o name`
  - `helm upgrade --install <release> <root>/helm/monitoring --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/34-prometheus/install-monitoring-config.sh`

### `get-prometheus-status`

Show a one-page health summary of Prometheus - pods, readiness, scrape targets and firing alerts.

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. This script reads the current Prometheus metrics and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get customresourcedefinition prometheuses.monitoring.coreos.com -o name`
  - `kubectl get prometheuses.monitoring.coreos.com -o name`
  - `kubectl get pods -o go-template=<fields>`
- **Another example:** `./scripts/34-prometheus/get-prometheus-status.sh --output json`

### `get-prometheus-targets`

List what Prometheus scrapes - every target with its health and last error.

A target is one shelf on the stock-taker's round. 'up' means the last visit worked; 'down' means the shelf could not be read, and its numbers are missing from the book since then.

- **Kind of operation:** reads only
- **Another example:** `./scripts/34-prometheus/get-prometheus-targets.sh --health down`

### `check-prometheus-targets`

Check that Prometheus has targets, that none is down, and that the monitors the toolkit expects are present.

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. This script inspects the Prometheus metrics and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **Another example:** `./scripts/34-prometheus/check-prometheus-targets.sh --output json`

### `query-prometheus`

Run a PromQL query and show the current result - one row per series.

PromQL is the question you ask the stock-taker's book. 'rate(x[5m])' means 'how fast did x grow, per second, over the last five minutes'; 'sum by (label)' adds the answers up per group.

- **Kind of operation:** reads only
- **Another example:** `./scripts/34-prometheus/query-prometheus.sh --query 'sum by (destination_workload, response_code) (rate(istio_requests_total[5m]))'`

### `query-prometheus-range`

Run a PromQL query over a period and show the values over time.

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. This script asks a question about the Prometheus metrics and prints the answer.

- **Kind of operation:** reads only
- **Another example:** `./scripts/34-prometheus/query-prometheus-range.sh --query 'sum by (deployment) (kube_deployment_status_replicas_available{namespace="demo"})' --since 30m --step 1m --output csv`

### `export-prometheus-results`

Run a PromQL query (current value or a period) and save the result to a file.

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. This script saves a copy of the Prometheus metrics to a file.

- **Kind of operation:** reads only
- **Another example:** `./scripts/34-prometheus/export-prometheus-results.sh --query 'sum(rate(istio_requests_total[5m]))' --since 2h --step 1m --output-file ./output/request-rate.csv`

### `get-prometheus-alerts`

List the alerts that are pending or firing right now.

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. This script reads the current Prometheus metrics and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **Another example:** `./scripts/34-prometheus/get-prometheus-alerts.sh --output json`

### `check-java-metrics`

Check that the metrics of the Java (Spring Boot) applications in a namespace arrive in Prometheus.

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. This script inspects the Prometheus metrics and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **Another example:** `./scripts/34-prometheus/check-java-metrics.sh --namespace demo --output json`

### `check-istio-metrics`

Check that Istio's traffic and control plane metrics arrive in Prometheus, and show mTLS share and error rate.

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. This script inspects the Prometheus metrics and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **Another example:** `./scripts/34-prometheus/check-istio-metrics.sh --output markdown`

### `create-service-monitor`

Create or update a ServiceMonitor - tell Prometheus to scrape the pods behind a Service.

A ServiceMonitor is an entry on the stock-taker's route plan: 'also visit every shelf with THIS label, read the numbers at THAT door'.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition servicemonitors.monitoring.coreos.com -o name`
  - `kubectl apply -f <generated manifest: ServiceMonitor>`
- **Another example:** `./scripts/34-prometheus/create-service-monitor.sh --namespace demo --name grocery-api --label app.kubernetes.io/name=grocery-api --port http-management --path /actuator/prometheus`

## 12. Expected output

| Script | What you should see |
|---|---|
| `install-prometheus` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `install-monitoring-config` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-prometheus-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-prometheus-targets` | The requested information on standard output. Progress and hints go to standard error. |
| `check-prometheus-targets` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `query-prometheus` | The requested information on standard output. Progress and hints go to standard error. |
| `query-prometheus-range` | The requested information on standard output. Progress and hints go to standard error. |
| `export-prometheus-results` | The requested information on standard output. Progress and hints go to standard error. |
| `get-prometheus-alerts` | The requested information on standard output. Progress and hints go to standard error. |
| `check-java-metrics` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-istio-metrics` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `create-service-monitor` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/34-prometheus/get-prometheus-status.sh` - Show a one-page health summary of Prometheus - pods, readiness, scrape targets and firing alerts.
- `./scripts/34-prometheus/check-prometheus-targets.sh` - Check that Prometheus has targets, that none is down, and that the monitors the toolkit expects are present.
- `./scripts/34-prometheus/check-prometheus-scraping.sh --namespace demo` - Check whether the pods of a namespace are scraped by Prometheus, and why not if they are missing.
- `./scripts/34-prometheus/check-service-monitors.sh --namespace demo` - Check the ServiceMonitors of a namespace - does each one select a Service, and does that Service have the named port?

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Reading "no data" as "no problem". | No data can mean the thing is not scraped at all. Check the target first. The toolkit never treats missing metrics as healthy. |
| A ServiceMonitor that selects nothing. | Labels must match the Service, and Prometheus must be allowed to watch that namespace. `check-service-monitors` checks both. |
| Using `rate()` on a gauge. | `rate()` is for counters that only go up. For a gauge use the value itself or `avg_over_time()`. |
| Labels with endless values (user ids, full URLs). | Every new value is a new series. Prometheus runs out of memory. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A target is DOWN. | `check-prometheus-scraping` |
| A query returns nothing. | `check-prometheus-targets` |
| Prometheus itself is unhealthy. | `diagnose-prometheus` |
| A monitor is ignored. | `check-service-monitors` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Prometheus and Grafana are not published through the gateway by default; use `port-forward-prometheus`.
- Metrics can reveal names, paths and volumes of traffic. Treat them as internal.
- In STRICT mTLS namespaces, scraping needs either a sidecar on Prometheus or a port-level exception; the monitoring chart documents both.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/34-prometheus/uninstall-monitoring-config.sh --dry-run` - Remove the toolkit's monitoring rules (scrape configuration, alert rules and dashboards).
- `./scripts/34-prometheus/uninstall-prometheus.sh --dry-run` - Remove the Prometheus monitoring stack (its stored metrics are lost; the CRDs and your monitors stay).

## 18. Official links

- <https://prometheus-operator.dev/docs/developer/getting-started/>
- <https://prometheus.io/docs/practices/naming/>
- <https://prometheus.io/docs/prometheus/latest/querying/basics/>
- <https://prometheus.io/docs/prometheus/latest/querying/api/>
- <https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack>
- <https://prometheus-operator.dev/docs/api-reference/api/>
- <https://istio.io/latest/docs/reference/config/metrics/>

---

Next: [Grafana Dashboards](28-Grafana-Dashboards.md) - Back to the [list of guides](README.md).
