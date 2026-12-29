# Production Readiness

> What must be true before real users arrive - a checklist with the script that checks each line.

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

The demonstration is built to teach. Production must also survive failures, load, mistakes and attacks. This guide lists the differences and how to check each one.

## 2. Why it matters

The same chart can run as a toy or as a service people depend on. The difference is in a dozen settings: replicas, limits, probes, disruption budgets, real certificates, backups, monitoring, access.

## 3. How it works

Go through the list below. Each line names a script that reads your cluster and says PASS, WARN or FAIL. A WARN is a decision you should make on purpose, not a fault.

**Availability:** more than one replica, spread over nodes, a PodDisruptionBudget, sessions that survive a pod restart. **Resources:** requests and limits on every container. **Health:** startup, readiness and liveness probes. **Security:** see the security guide. **Data:** tested backups. **Operations:** monitoring, alerts, a runbook.

## 4. Grocery store analogy

Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be?

## 5. School analogy

Security checks are like the caretaker's evening round: are the doors locked and the windows shut?

## 6. Architecture diagram

**Complete platform architecture**

```mermaid
flowchart TB
  B["Browser"] -->|"HTTPS"| GW["Istio ingress gateway"]
  GW --> HOME["java-home (public)"]
  GW --> WEB["java-web-client (login)"]
  GW --> ADMIN["java-admin (admin role)"]
  GW --> API["java-api-server (tokens)"]
  GW --> KC["Keycloak"]
  WEB -->|"Bearer token"| API
  ADMIN -->|"Bearer token"| API
  SVC["java-service-client"] -->|"client credentials token"| API
  WEB -. "sign-in" .-> KC
  ADMIN -. "sign-in" .-> KC
  SVC -. "token" .-> KC
  API -. "signing keys" .-> KC
  KC --> PG[("PostgreSQL")]
  MC["java-mtls-client"] ==>|"mutual TLS"| MS["java-mtls-server"]
  KEDA["KEDA"] -. "scales" .-> API
  PROM["Prometheus"] -. "scrapes" .-> API
  PROM --> GRAF["Grafana"]
  ISTIOD["istiod"] -. "certificates and rules" .-> GW
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- A cluster that is meant for production: several nodes, a supported Kubernetes version, a real load balancer and storage.
- Read access for the checks.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Workloads: `check-deployment-readiness`, `check-deployment-resources`, `get-pods-without-probes`, `get-pod-disruption-budgets`.
2. Security: `check-namespace-security` and `generate-security-report`.
3. Certificates: `check-certificate-expiration`.
4. Versions: `check-version-compatibility`.
5. Data: `backup-namespace` plus a restore test.
6. Everything in one report: `generate-full-platform-report`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `PROTECTED_CONTEXTS` | `*prod*,*production*` | Put your production context here: destructive scripts then refuse to run in it. |
| `PROTECTED_NAMESPACES` | `default,kube-system,kube-public,kube-node-lease,istio-system,aks-istio-system,gatekeeper-system,calico-system,tigera-operator` | Namespaces that must never be deleted by the toolkit. |
| `DEFAULT_TIMEOUT` | `300` | Raise it for large clusters. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check that a Deployment has readiness probes and that all of its replicas are Ready | `./scripts/06-deployments/check-deployment-readiness.sh --namespace demo --name grocery-api` | `scripts\06-deployments\check-deployment-readiness.bat --namespace demo --name grocery-api` |
| Check that every container of a Deployment declares CPU and memory requests and a memory limit | `./scripts/06-deployments/check-deployment-resources.sh --namespace demo --name grocery-api` | `scripts\06-deployments\check-deployment-resources.bat --namespace demo --name grocery-api` |
| List containers that have no readiness probe or no liveness probe | `./scripts/41-security/get-pods-without-probes.sh --namespace demo` | `scripts\41-security\get-pods-without-probes.bat --namespace demo` |
| List containers that lack CPU or memory requests or a memory limit | `./scripts/41-security/get-pods-without-limits.sh --namespace demo` | `scripts\41-security\get-pods-without-limits.bat --namespace demo` |
| List PodDisruptionBudgets and how many pods may be disrupted right now | `./scripts/06-deployments/get-pod-disruption-budgets.sh --namespace demo` | `scripts\06-deployments\get-pod-disruption-budgets.bat --namespace demo` |
| Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets) | `./scripts/41-security/check-namespace-security.sh --namespace demo` | `scripts\41-security\check-namespace-security.bat --namespace demo` |
| Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates | `./scripts/38-certificates/check-certificate-expiration.sh --namespace istio-ingress` | `scripts\38-certificates\check-certificate-expiration.bat --namespace istio-ingress` |
| Check that the installed tools and the cluster fit the pinned, tested versions | `./scripts/00-prerequisites/check-version-compatibility.sh` | `scripts\00-prerequisites\check-version-compatibility.bat` |
| List CPU, memory and pod capacity of every node, and what is left for workloads | `./scripts/02-cluster/get-cluster-capacity.sh` | `scripts\02-cluster\get-cluster-capacity.bat` |
| Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA | `./scripts/44-reporting/generate-full-platform-report.sh --namespace demo` | `scripts\44-reporting\generate-full-platform-report.bat --namespace demo` |

## 11. Explanation of every command

### `check-deployment-readiness`

Check that a Deployment has readiness probes and that all of its replicas are Ready.

A Deployment is like the staffing plan for one counter: it says how many employees should be working and which uniform (image) they wear. This script inspects the deployments and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployment <name> -o name`
  - `kubectl get deployment <name> -o go-template=<fields>`
  - `kubectl get deployment <name> -o jsonpath={.spec.replicas}`
  - `kubectl get pods --selector=<sel> -o go-template=<fields>`
- **Another example:** `./scripts/06-deployments/check-deployment-readiness.sh --namespace demo --name grocery-api --output json`

### `check-deployment-resources`

Check that every container of a Deployment declares CPU and memory requests and a memory limit.

A Deployment is like the staffing plan for one counter: it says how many employees should be working and which uniform (image) they wear. This script inspects the deployments and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployment <name> -o name`
  - `kubectl get deployment <name> -o go-template=<fields>`
  - `kubectl get pods --selector=<sel> -o go-template=<fields>`
- **Another example:** `./scripts/06-deployments/check-deployment-resources.sh --namespace demo --name grocery-api --output json`

### `get-pods-without-probes`

List containers that have no readiness probe or no liveness probe.

Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be? This script reads the current security settings and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/41-security/get-pods-without-probes.sh --namespace demo --output json`

### `get-pods-without-limits`

List containers that lack CPU or memory requests or a memory limit.

Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be? This script reads the current security settings and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/41-security/get-pods-without-limits.sh --namespace demo --output json`

### `get-pod-disruption-budgets`

List PodDisruptionBudgets and how many pods may be disrupted right now.

Workloads are the different kinds of staffing plans in the store: permanent counters, one-off tasks and scheduled chores. This script reads the current workloads and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get poddisruptionbudgets [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/06-deployments/get-pod-disruption-budgets.sh --namespace demo --output json`

### `check-namespace-security`

Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets).

Security checks are like the evening walk-through of the store: are the doors locked, is the safe closed, is anyone where they should not be? This script inspects the security settings and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get namespace <ns> -o go-template=<fields>`
  - `kubectl get pods -o go-template=<fields>`
  - `kubectl get networkpolicies -o go-template=<fields>`
  - `kubectl get resourcequotas -o go-template=<fields>`
- **Another example:** `./scripts/41-security/check-namespace-security.sh --namespace demo --output json`

### `check-certificate-expiration`

Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script inspects the certificates and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get customresourcedefinition certificates.cert-manager.io -o name`
  - `kubectl get certificates.cert-manager.io -o go-template=<fields>`
- **Another example:** `./scripts/38-certificates/check-certificate-expiration.sh --namespace demo --min-days 60 --output json`

### `check-version-compatibility`

Check that the installed tools and the cluster fit the pinned, tested versions.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get crd gateways.gateway.networking.k8s.io`
  - `kubectl get crd gateways.gateway.networking.k8s.io -o jsonpath={.metadata.annotations.gateway\.networking\.k8s\.io/bundle-version}`
- **Another example:** `./scripts/00-prerequisites/check-version-compatibility.sh --output json`

### `get-cluster-capacity`

List CPU, memory and pod capacity of every node, and what is left for workloads.

A node is like one work area of the store with its own counters and power outlets; employees (pods) are placed on it. This script reads the current nodes and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get nodes [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/02-cluster/get-cluster-capacity.sh --output json`

### `generate-full-platform-report`

Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA.

A report is like the end-of-day summary for the manager: the important numbers on one page. This script collects information about the reports and writes a report you can save or share.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `mkdir -p <dir>`
  - `toolkit script: generate-cluster-health-report --output html --output-file <dir>/cluster-health.html [--context=<ctx>]`
  - `toolkit script: generate-namespace-report --namespace <ns> --output html --output-file <dir>/namespace.html [--context=<ctx>]`
  - `toolkit script: generate-error-report --namespace <ns> --output html --output-file <dir>/errors.html [--context=<ctx>]`
  - `toolkit script: generate-network-report --namespace <ns> --output html --output-file <dir>/network.html [--context=<ctx>]`
  - `toolkit script: generate-storage-report --namespace <ns> --output html --output-file <dir>/storage.html [--context=<ctx>]`
  - ... and 5 more (see `--help`)
- **Another example:** `./scripts/44-reporting/generate-full-platform-report.sh --namespace demo --output-dir /tmp/reports`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-deployment-readiness` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-deployment-resources` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-pods-without-probes` | A table with one row per item. Columns: NAMESPACE, POD, CONTAINER, STARTUP, READINESS, LIVENESS. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-pods-without-limits` | A table with one row per item. Columns: NAMESPACE, POD, CONTAINER, CPU-REQUEST, MEMORY-REQUEST, CPU-LIMIT, MEMORY-LIMIT, QOS. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-pod-disruption-budgets` | A table with one row per item. Columns: NAMESPACE, NAME, MIN-AVAILABLE, MAX-UNAVAILABLE, CURRENT-HEALTHY, DESIRED-HEALTHY, ALLOWED-DISRUPTIONS, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `check-namespace-security` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-certificate-expiration` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-version-compatibility` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-cluster-capacity` | A table with one row per item. Columns: NODE, CPU, CPU-ALLOCATABLE, MEMORY, MEMORY-ALLOCATABLE, PODS, EPHEMERAL-STORAGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `generate-full-platform-report` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/44-reporting/generate-full-platform-report.sh --namespace demo` - Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA.
- `./scripts/41-security/check-namespace-security.sh --namespace demo` - Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets).
- `./scripts/00-prerequisites/check-version-compatibility.sh` - Check that the installed tools and the cluster fit the pinned, tested versions.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Taking the demonstration values to production. | Use the `values-aks.yaml`-style files as a start and review every line: replicas, hosts, resources. |
| One replica of Keycloak or the gateway. | One pod restart is then an outage. Run at least two, on different nodes. |
| Sessions kept in the memory of one pod. | Use sticky sessions or a shared session store before you add replicas to the web applications. |
| The demonstration users and the demonstration CA. | Remove both. Use your identity source and your CA. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| Pods are evicted or throttled. | `check-deployment-resources` |
| An upgrade caused downtime. | `get-pod-disruption-budgets` |
| You are unsure about versions. | `check-version-compatibility` |
| You need the whole picture. | `generate-full-platform-report` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Run Keycloak in production mode with HTTPS and a real host name.
- Keep administration interfaces off the public gateway.
- Rotate secrets and certificates on a schedule, and practise it.
- Limit who may deploy; review changes before they reach the cluster.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

The checks only read.

## 18. Official links

- <https://learn.microsoft.com/azure/aks/best-practices>
- <https://istio.io/latest/docs/ops/best-practices/>
- <https://www.keycloak.org/server/configuration-production>
- <https://kubernetes.io/docs/setup/production-environment/>
- <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/>
- <https://kubernetes.io/docs/concepts/workloads/controllers/job/>
- <https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/>
- <https://kubernetes.io/docs/concepts/security/pod-security-standards/>
- <https://kubernetes.io/docs/concepts/security/pod-security-admission/>
- <https://kubernetes.io/docs/concepts/security/security-checklist/>

---

Next: [Testing Guide](37-Testing-Guide.md) - Back to the [list of guides](README.md).
