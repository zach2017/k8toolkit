# Kiali and Tracing

> See who calls whom (Kiali) and follow one request through every service it touches (tracing).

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

**Kiali** draws the mesh as a map: services as dots, calls as arrows, colours for errors. **Tracing** follows a single request: which services it passed, in which order, and how long each took.

## 2. Why it matters

In a system of many services, "the page is slow" has many possible causes. The map shows where errors pile up; a trace shows which hop of one slow request took the time.

## 3. How it works

Kiali reads traffic numbers from Prometheus and configuration from istiod. For tracing, the sidecars and the Java applications send **spans** to an OpenTelemetry collector, which passes them to Jaeger. A trace is all spans with the same trace id.

Only a share of requests is traced (sampling), so that tracing does not slow the system down.

## 4. Grocery store analogy

Tracing is like following one customer's receipt through the store: entrance, bakery, till - with the time spent at each stop.

## 5. School analogy

Tracing is like following one hall pass through the school: office, library, classroom - with the time spent at each stop.

## 6. Architecture diagram

**Kiali and tracing**

```mermaid
flowchart LR
  P["Sidecar proxies"] -->|"spans"| OT["OpenTelemetry collector"]
  J["Java agent"] -->|"spans"| OT
  OT --> JA["Jaeger"]
  PROM["Prometheus"] --> KI["Kiali"]
  ISTIOD["istiod"] --> KI
  JA --> KI
  KI --> U["You: a map of who calls whom"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- Istio and Prometheus.
- `kubectl` and `helm`.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Install Kiali: `install-kiali`, then `get-kiali-status`.
2. Open it: `port-forward-kiali` and sign in with the token from `get-kiali-login-token`.
3. Tracing: `install-opentelemetry` and `install-jaeger`.
4. Switch it on in the mesh: `enable-istio-tracing`. For the Java applications: `configure-java-tracing`.
5. Check the whole chain: `check-distributed-tracing`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `MONITORING_NAMESPACE` | `monitoring` | Namespace of the tracing tools. |
| `ISTIO_NAMESPACE` | `istio-system` | Namespace of Kiali, next to istiod. |
| `KIALI_HOST` | `kiali.demo.local` | Host name, if you decide to publish Kiali. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Install the Kiali server with its official Helm chart (read-only, token sign-in, not exposed) | `./scripts/36-kiali/install-kiali.sh --dry-run` | `scripts\36-kiali\install-kiali.bat --dry-run` |
| Show the state of Kiali - pods, Service, sign-in method and the services it reads from | `./scripts/36-kiali/get-kiali-status.sh` | `scripts\36-kiali\get-kiali-status.bat` |
| Create a short-lived Kubernetes token for signing in to Kiali and save it to a private file (it is not shown) | `./scripts/36-kiali/get-kiali-login-token.sh --token-file ./secrets/kiali-token.txt` | `scripts\36-kiali\get-kiali-login-token.bat --token-file .\secrets/kiali-token.txt` |
| Forward a local port to the Kiali console (for your eyes only) | `./scripts/36-kiali/port-forward-kiali.sh` | `scripts\36-kiali\port-forward-kiali.bat` |
| Install the OpenTelemetry Operator, which can add the OpenTelemetry Java agent to pods without changing their image | `./scripts/37-tracing/install-opentelemetry.sh --dry-run` | `scripts\37-tracing\install-opentelemetry.bat --dry-run` |
| Install Jaeger (version 2, all-in-one, traces kept in memory) for the tracing demonstration | `./scripts/37-tracing/install-jaeger.sh --dry-run` | `scripts\37-tracing\install-jaeger.bat --dry-run` |
| Tell the Istio sidecars (of one namespace, or the whole mesh) to record traces and send them to the tracing backend | `./scripts/37-tracing/enable-istio-tracing.sh --namespace demo --dry-run` | `scripts\37-tracing\enable-istio-tracing.bat --namespace demo --dry-run` |
| Switch tracing on (or off) for a Java Deployment by letting the OpenTelemetry Operator inject the Java agent | `./scripts/37-tracing/configure-java-tracing.sh --namespace demo --deployment java-api-server --dry-run` | `scripts\37-tracing\configure-java-tracing.bat --namespace demo --deployment java-api-server --dry-run` |
| Show the state of Jaeger - pods, Service ports and whether the mesh is configured to send traces to it | `./scripts/37-tracing/get-jaeger-status.sh` | `scripts\37-tracing\get-jaeger-status.bat` |
| Forward a local port to the Jaeger user interface (for your eyes only) | `./scripts/37-tracing/port-forward-jaeger.sh` | `scripts\37-tracing\port-forward-jaeger.bat` |
| Check the whole tracing chain - backend, mesh configuration, application agents - and show which services have delivered traces | `./scripts/37-tracing/check-distributed-tracing.sh` | `scripts\37-tracing\check-distributed-tracing.bat` |

## 11. Explanation of every command

### `install-kiali`

Install the Kiali server with its official Helm chart (read-only, token sign-in, not exposed).

Kiali is the store's security monitor wall: one screen that shows every aisle, who walks where, where a queue builds up and which doors are locked.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get services --namespace=<monitoring_namespace> prometheus-operated -o name`
  - `helm upgrade --install <pinned kiali chart from config/versions.yaml> --wait`
- **Another example:** `./scripts/36-kiali/install-kiali.sh`

### `get-kiali-status`

Show the state of Kiali - pods, Service, sign-in method and the services it reads from.

Kiali is like a live floor plan of the store that shows which departments are talking to each other. This script reads the current Kiali views and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get configmaps --selector=app.kubernetes.io/name=kiali -o go-template=<fields>`
  - `kubectl get services --selector=app.kubernetes.io/name=kiali -o name`
  - `kubectl get deployments --selector=app.kubernetes.io/name=kiali -o go-template=<fields>`
  - `kubectl get services --selector=app.kubernetes.io/name=kiali -o go-template=<fields>`
  - `kubectl get services --namespace=<monitoring_namespace> prometheus-operated -o name`
- **Another example:** `./scripts/36-kiali/get-kiali-status.sh --output json`

### `get-kiali-login-token`

Create a short-lived Kubernetes token for signing in to Kiali and save it to a private file (it is not shown).

Kiali is like a live floor plan of the store that shows which departments are talking to each other. This script reads the current Kiali views and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get serviceaccount <service-account> -o name`
  - `kubectl create token <service-account> --duration=<secs>s`
- **Another example:** `./scripts/36-kiali/get-kiali-login-token.sh --token-file ./secrets/kiali-token.txt --duration 30m --force`

### `port-forward-kiali`

Forward a local port to the Kiali console (for your eyes only).

Kiali is like a live floor plan of the store that shows which departments are talking to each other. This script opens a temporary tunnel from this computer to something inside the cluster.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl get services --selector=app.kubernetes.io/name=kiali -o name`
  - `kubectl port-forward --namespace=<ns> --address=<address> <svc> <local-port>:20001`
- **Another example:** `./scripts/36-kiali/port-forward-kiali.sh --local-port 30001`

### `install-opentelemetry`

Install the OpenTelemetry Operator, which can add the OpenTelemetry Java agent to pods without changing their image.

Tracing is like following one customer's receipt through the store: entrance, bakery, till - with the time spent at each stop. This script installs the pinned version of the traces with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl create namespace <monitoring_namespace> --dry-run=client -o yaml | kubectl apply -f -`
  - `helm upgrade --install <pinned opentelemetry chart from config/versions.yaml> --wait`
- **Another example:** `./scripts/37-tracing/install-opentelemetry.sh`

### `install-jaeger`

Install Jaeger (version 2, all-in-one, traces kept in memory) for the tracing demonstration.

Jaeger is the store's parcel tracker: every request gets a tracking number (the trace ID), and each station it passes stamps the time. Afterwards you can read the whole route and see where it waited.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl create namespace <monitoring_namespace> --dry-run=client -o yaml | kubectl apply -f -`
  - `helm upgrade --install <pinned jaeger chart from config/versions.yaml> --wait`
- **Another example:** `./scripts/37-tracing/install-jaeger.sh`

### `enable-istio-tracing`

Tell the Istio sidecars (of one namespace, or the whole mesh) to record traces and send them to the tracing backend.

Tracing is like following one customer's receipt through the store: entrance, bakery, till - with the time spent at each stop. This script switches a feature on for the traces.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get configmap istio --namespace=<istio_namespace> -o go-template=<fields>`
  - `kubectl apply -f <generated manifest: Telemetry>`
- **Another example:** `./scripts/37-tracing/enable-istio-tracing.sh --namespace demo --sampling 100`

### `configure-java-tracing`

Switch tracing on (or off) for a Java Deployment by letting the OpenTelemetry Operator inject the Java agent.

The agent is a courier who rides along inside the application: it notes every incoming and outgoing call and copies the tracking number (trace ID) onto every parcel the application sends on.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get deployment <deployment> -o name`
  - `kubectl patch deployment <deployment> --type=merge --patch-file=<tmp>/inject.json (adds --dry-run=server with --dry-run)`
  - `kubectl get customresourcedefinition instrumentations.opentelemetry.io -o name`
  - `kubectl apply -f <generated manifest: Instrumentation>`
- **Another example:** `./scripts/37-tracing/configure-java-tracing.sh --namespace demo --deployment java-api-server`

### `get-jaeger-status`

Show the state of Jaeger - pods, Service ports and whether the mesh is configured to send traces to it.

Tracing is like following one customer's receipt through the store: entrance, bakery, till - with the time spent at each stop. This script reads the current traces and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get services --selector=app.kubernetes.io/name=jaeger -o name`
  - `kubectl get deployments --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>`
  - `kubectl get services --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>`
- **Another example:** `./scripts/37-tracing/get-jaeger-status.sh --output json`

### `port-forward-jaeger`

Forward a local port to the Jaeger user interface (for your eyes only).

Tracing is like following one customer's receipt through the store: entrance, bakery, till - with the time spent at each stop. This script opens a temporary tunnel from this computer to something inside the cluster.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl get deployments --selector=app.kubernetes.io/name=jaeger -o name`
  - `kubectl port-forward --namespace=<ns> --address=<address> <dep> <local-port>:16686`
- **Another example:** `./scripts/37-tracing/port-forward-jaeger.sh --local-port 26686`

### `check-distributed-tracing`

Check the whole tracing chain - backend, mesh configuration, application agents - and show which services have delivered traces.

Tracing is like following one customer's receipt through the store: entrance, bakery, till - with the time spent at each stop. This script inspects the traces and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>`
  - `kubectl get deployments --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>`
  - `kubectl get services --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>`
  - `kubectl get configmap istio --namespace=<istio_namespace> -o go-template=<fields>`
  - `kubectl get telemetries.telemetry.istio.io --all-namespaces -o go-template=<fields>`
  - `kubectl get customresourcedefinition instrumentations.opentelemetry.io -o name`
  - ... and 2 more (see `--help`)
- **Another example:** `./scripts/37-tracing/check-distributed-tracing.sh --output markdown`

## 12. Expected output

| Script | What you should see |
|---|---|
| `install-kiali` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-kiali-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-kiali-login-token` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `port-forward-kiali` | The requested information on standard output. Progress and hints go to standard error. |
| `install-opentelemetry` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `install-jaeger` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `enable-istio-tracing` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `configure-java-tracing` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-jaeger-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `port-forward-jaeger` | The requested information on standard output. Progress and hints go to standard error. |
| `check-distributed-tracing` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/36-kiali/get-kiali-status.sh` - Show the state of Kiali - pods, Service, sign-in method and the services it reads from.
- `./scripts/37-tracing/get-jaeger-status.sh` - Show the state of Jaeger - pods, Service ports and whether the mesh is configured to send traces to it.
- `./scripts/37-tracing/check-distributed-tracing.sh` - Check the whole tracing chain - backend, mesh configuration, application agents - and show which services have delivered traces.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Tracing 100 percent of requests in production. | It costs CPU, memory and storage. Sample a small share. |
| Traces that break at every service. | The applications must pass the trace headers on. The Java agent does it; hand-written HTTP calls may not. |
| Publishing Kiali to the internet. | It shows your whole architecture. Keep it behind port-forward or strong sign-in. |
| An empty Kiali graph. | Kiali draws traffic. Send some requests, and check that Prometheus scrapes the sidecars. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| Kiali shows no graph. | `check-istio-metrics` |
| No traces arrive. | `check-distributed-tracing` |
| Kiali cannot sign you in. | `get-kiali-login-token` |
| The collector reports errors. | `get-opentelemetry-logs` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Kiali and Jaeger are not published through the gateway by default.
- The Kiali login token is short-lived and printed only when you ask for it.
- Traces can contain URLs and header names. Do not put personal data into span attributes.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/37-tracing/disable-istio-tracing.sh --namespace demo --dry-run` - Stop the Istio sidecars (of one namespace, or the whole mesh) from recording traces - removes the Telemetry object that enable-istio-tracing made.
- `./scripts/37-tracing/uninstall-jaeger.sh --dry-run` - Remove Jaeger (all stored traces are lost).
- `./scripts/37-tracing/uninstall-opentelemetry.sh --dry-run` - Remove the OpenTelemetry Operator (pods keep an already injected agent until they restart).
- `./scripts/36-kiali/uninstall-kiali.sh --dry-run` - Remove the Kiali server (nothing in the mesh depends on it).

## 18. Official links

- <https://www.jaegertracing.io/docs/>
- <https://opentelemetry.io/docs/>
- <https://istio.io/latest/docs/tasks/observability/distributed-tracing/>
- <https://kiali.io/docs/>
- <https://kiali.io/docs/installation/installation-guide/install-with-helm/>
- <https://kiali.io/docs/configuration/authentication/token/>
- <https://kiali.io/docs/configuration/p8s-jaeger-grafana/>
- <https://www.jaegertracing.io/docs/latest/>
- <https://opentelemetry.io/docs/platforms/kubernetes/operator/automatic/>
- <https://istio.io/latest/docs/tasks/observability/distributed-tracing/opentelemetry/>

---

Next: [Certificate Management](30-Certificate-Management.md) - Back to the [list of guides](README.md).
