# Grafana Dashboards

> Turn the numbers into pictures: install Grafana, connect it to Prometheus and load the toolkit's dashboards.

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

Grafana draws dashboards from the numbers in Prometheus: lines, gauges and tables that show at a glance whether something is off.

## 2. Why it matters

A person sees a line bending upwards much faster than they read numbers. A good dashboard answers "is it healthy?" in five seconds and "where is the problem?" in thirty.

## 3. How it works

Grafana reads from Prometheus through a **data source**. Dashboards are JSON files. The toolkit ships dashboards for the Java applications, Istio traffic, KEDA scaling and Keycloak, built by `tools/build-dashboards.py`, and loads them as ConfigMaps.

The administrator password is generated into a Secret. Grafana is reached by port-forward unless you decide to publish it.

## 4. Grocery store analogy

Grafana is like the manager's dashboard on the office wall: charts drawn from the activity records.

## 5. School analogy

Grafana is like the principal's dashboard: charts drawn from the attendance records.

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

- Prometheus (see the Prometheus guide).
- `kubectl` and `helm`.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Create the admin Secret: `create-grafana-admin-secret`.
2. Install: `install-grafana`.
3. Connect it: `configure-grafana-datasource`.
4. Load dashboards: `import-grafana-dashboard`, or all of them with `install-monitoring-config`.
5. Open it: `port-forward-grafana`, then browse to the address it prints.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `MONITORING_NAMESPACE` | `monitoring` | Namespace of Grafana. |
| `GRAFANA_SERVICE` | `monitoring-grafana:80` | Service name of Grafana. |
| `GRAFANA_HOST` | `grafana.demo.local` | Host name, if you decide to publish it. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Create the Secret with Grafana's administrator (user name and a generated or given password) | `./scripts/35-grafana/create-grafana-admin-secret.sh --dry-run` | `scripts\35-grafana\create-grafana-admin-secret.bat --dry-run` |
| Install a standalone Grafana (only for clusters that do not already have the one from the monitoring stack) | `./scripts/35-grafana/install-grafana.sh --dry-run` | `scripts\35-grafana\install-grafana.bat --dry-run` |
| Show the state of Grafana - pods, Service, administrator secret, data sources and dashboards | `./scripts/35-grafana/get-grafana-status.sh` | `scripts\35-grafana\get-grafana-status.bat` |
| Add or update a Grafana data source (Prometheus, Jaeger, Loki or Tempo) through a labelled ConfigMap | `./scripts/35-grafana/configure-grafana-datasource.sh --name jaeger --type jaeger --url http://jaeger.monitoring.svc.cluster.local:16686 --dry-run` | `scripts\35-grafana\configure-grafana-datasource.bat --name jaeger --type jaeger --url http://jaeger.monitoring.svc.cluster.local:16686 --dry-run` |
| List the ConfigMaps that provide Grafana data sources | `./scripts/35-grafana/get-grafana-datasources.sh` | `scripts\35-grafana\get-grafana-datasources.bat` |
| Load a dashboard (a JSON file exported from Grafana) into Grafana through a labelled ConfigMap | `./scripts/35-grafana/import-grafana-dashboard.sh --name java-applications --file ./helm/monitoring/dashboards/java-applications.json --folder Toolkit --dry-run` | `scripts\35-grafana\import-grafana-dashboard.bat --name java-applications --file .\helm/monitoring/dashboards/java-applications.json --folder Toolkit --dry-run` |
| List the dashboards that are provided to Grafana through ConfigMaps, with their folder | `./scripts/35-grafana/list-grafana-dashboards.sh` | `scripts\35-grafana\list-grafana-dashboards.bat` |
| Forward a local port to Grafana (for your eyes only) and say how to sign in | `./scripts/35-grafana/port-forward-grafana.sh` | `scripts\35-grafana\port-forward-grafana.bat` |

## 11. Explanation of every command

### `create-grafana-admin-secret`

Create the Secret with Grafana's administrator (user name and a generated or given password).

A Secret is like the safe in the back office: it holds keys and codes. In Kubernetes the contents are only encoded (base64), not encrypted, so treat access to it like access to the safe. This script creates new Secrets from the options you give it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get namespace <ns> -o name`
  - `kubectl create namespace <ns> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl get secret <name> -o name`
  - `kubectl create secret generic <name> --from-literal=admin-user=<username> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl patch secret <name> --type=merge --patch-file=<tmp>/admin-password.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/35-grafana/create-grafana-admin-secret.sh`

### `install-grafana`

Install a standalone Grafana (only for clusters that do not already have the one from the monitoring stack).

Grafana is like the manager's dashboard on the office wall: charts drawn from the activity records. This script installs the pinned version of the Grafana dashboards with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get deployments --namespace=<monitoring_namespace> --selector=app.kubernetes.io/name=grafana -o name`
  - `helm status <release> --namespace=<monitoring_namespace> --output=json`
  - `kubectl create namespace <monitoring_namespace> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl get secret grafana-admin --namespace=<monitoring_namespace> -o name`
  - `helm upgrade --install <pinned grafana chart from config/versions.yaml> --wait`
- **Another example:** `./scripts/35-grafana/install-grafana.sh`

### `get-grafana-status`

Show the state of Grafana - pods, Service, administrator secret, data sources and dashboards.

Grafana is like the manager's dashboard on the office wall: charts drawn from the activity records. This script reads the current Grafana dashboards and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get services --selector=app.kubernetes.io/name=grafana -o name`
  - `kubectl get deployments --selector=app.kubernetes.io/name=grafana -o go-template=<fields>`
  - `kubectl get services --selector=app.kubernetes.io/name=grafana -o go-template=<fields>`
  - `kubectl get secret grafana-admin -o name`
- **Another example:** `./scripts/35-grafana/get-grafana-status.sh --output json`

### `configure-grafana-datasource`

Add or update a Grafana data source (Prometheus, Jaeger, Loki or Tempo) through a labelled ConfigMap.

Grafana is like the manager's dashboard on the office wall: charts drawn from the activity records. This script sets up the Grafana dashboards so the parts of the platform work together.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: ConfigMap>`
- **Another example:** `./scripts/35-grafana/configure-grafana-datasource.sh --name jaeger --type jaeger --url http://jaeger.monitoring.svc.cluster.local:16686`

### `get-grafana-datasources`

List the ConfigMaps that provide Grafana data sources.

Grafana is like the manager's dashboard on the office wall: charts drawn from the activity records. This script reads the current Grafana dashboards and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get configmaps --all-namespaces --selector=grafana_datasource -o go-template=<columns>`
- **Another example:** `./scripts/35-grafana/get-grafana-datasources.sh --output json`

### `import-grafana-dashboard`

Load a dashboard (a JSON file exported from Grafana) into Grafana through a labelled ConfigMap.

Grafana is like the manager's dashboard on the office wall: charts drawn from the activity records. This script loads saved Grafana dashboards into the target system.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl create configmap grafana-dashboard-<name> --from-file=<name>.json=<file> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl label configmap grafana-dashboard-<name> grafana_dashboard=1 app.kubernetes.io/managed-by=k8s-platform-toolkit --overwrite (adds --dry-run=server with --dry-run)`
  - `kubectl annotate configmap grafana-dashboard-<name> grafana_folder=<folder> --overwrite (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/35-grafana/import-grafana-dashboard.sh --name my-board --file ./my-board.json`

### `list-grafana-dashboards`

List the dashboards that are provided to Grafana through ConfigMaps, with their folder.

Grafana is like the manager's dashboard on the office wall: charts drawn from the activity records. This script lists the Grafana dashboards that exist right now.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get configmaps --all-namespaces --selector=grafana_dashboard -o go-template=<columns>`
- **Another example:** `./scripts/35-grafana/list-grafana-dashboards.sh --output json`

### `port-forward-grafana`

Forward a local port to Grafana (for your eyes only) and say how to sign in.

Grafana is like the manager's dashboard on the office wall: charts drawn from the activity records. This script opens a temporary tunnel from this computer to something inside the cluster.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl get services --selector=app.kubernetes.io/name=grafana -o name`
  - `kubectl get services --selector=app.kubernetes.io/name=grafana -o go-template=<fields>`
  - `kubectl port-forward --namespace=<ns> --address=<address> <svc> <local-port>:<port>`
- **Another example:** `./scripts/35-grafana/port-forward-grafana.sh --local-port 13000`

## 12. Expected output

| Script | What you should see |
|---|---|
| `create-grafana-admin-secret` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `install-grafana` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-grafana-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `configure-grafana-datasource` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-grafana-datasources` | A table with one row per item. Columns: NAMESPACE, NAME, FILES, CREATED. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `import-grafana-dashboard` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `list-grafana-dashboards` | A table with one row per item. Columns: NAMESPACE, NAME, FOLDER, FILES, CREATED. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `port-forward-grafana` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/35-grafana/get-grafana-status.sh` - Show the state of Grafana - pods, Service, administrator secret, data sources and dashboards.
- `./scripts/35-grafana/get-grafana-datasources.sh` - List the ConfigMaps that provide Grafana data sources.
- `./scripts/35-grafana/list-grafana-dashboards.sh` - List the dashboards that are provided to Grafana through ConfigMaps, with their folder.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Publishing Grafana with the default password. | There is no default password here: it is generated. Still, do not publish dashboards without need. |
| Editing a loaded dashboard in the browser and losing it. | Dashboards from ConfigMaps are reset at restart. Export the JSON and load it properly. |
| Panels that say "No data". | First check the query in Prometheus (`query-prometheus`), then the data source. |
| Too many panels. | Start with the four golden signals: traffic, errors, latency, saturation. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| Grafana does not start. | `get-grafana-logs` |
| Panels show "No data". | `check-prometheus-targets` |
| The data source test fails. | `get-grafana-datasources` |
| You cannot sign in. | `get-grafana-status` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Grafana is not published through the gateway by default.
- The admin password exists only in a Secret.
- Anonymous access is off. Give viewers a viewer role, not the admin account.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/35-grafana/uninstall-grafana.sh --dry-run` - Remove the standalone Grafana (dashboards and data sources kept in ConfigMaps stay).

## 18. Official links

- <https://grafana.com/docs/grafana/latest/datasources/prometheus/>
- <https://grafana.com/docs/grafana/latest/administration/provisioning/>
- <https://github.com/grafana-community/helm-charts/tree/main/charts/grafana>
- <https://grafana.com/docs/grafana/latest/dashboards/>

---

Next: [Kiali and Tracing](29-Kiali-and-Tracing.md) - Back to the [list of guides](README.md).
