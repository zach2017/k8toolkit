# Troubleshooting

> From "it does not work" to a cause: start broad, follow the request, and keep facts apart from guesses.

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

Troubleshooting is finding out why reality differs from what you asked for. The toolkit has a `diagnose-` script for each common situation. Each one collects the facts for that situation and tells you what they mean.

## 2. Why it matters

Under pressure people change things at random, and then nobody knows what fixed it or what made it worse. A fixed path - look, understand, then change one thing - is faster and leaves the system in a known state.

## 3. How it works

Go from outside to inside, or follow the request: cluster, node, pod, Service, gateway, sign-in. Each diagnose script prints three kinds of lines: **confirmed** findings (it saw this), **possible** causes (this would explain it - check with the script named next to it), and next steps.

Diagnose scripts **never change anything**. They do not restart, delete or "fix".

## 4. Grocery store analogy

Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix.

## 5. School analogy

Troubleshooting is like the school nurse's routine: look and measure first, then explain, and only then treat.

## 6. Architecture diagram

**Troubleshooting flow**

```mermaid
flowchart TB
  S["Something does not work"] --> A{"Does the cluster answer?"}
  A -->|"no"| A1["check-cluster-connectivity"]
  A -->|"yes"| B{"Are the pods ready?"}
  B -->|"no"| B1["diagnose-pod, diagnose-deployment"]
  B -->|"yes"| C{"Does the Service have endpoints?"}
  C -->|"no"| C1["diagnose-service"]
  C -->|"yes"| D{"Does the request reach the gateway?"}
  D -->|"no"| D1["diagnose-ingress-gateway"]
  D -->|"yes"| E{"Which status code?"}
  E -->|"401 or 403"| E1["diagnose-401, diagnose-403"]
  E -->|"404"| E2["diagnose-404"]
  E -->|"502, 503, 504"| E3["diagnose-502, diagnose-503, diagnose-504"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` with read access. Some checks start a short-lived test pod.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Start broad: `get-cluster-health`, then `diagnose-namespace`.
2. Go to the thing that fails: `diagnose-deployment`, `diagnose-pod` or `diagnose-service`.
3. For a status code use the matching script: `diagnose-401`, `diagnose-403`, `diagnose-404`, `diagnose-502`, `diagnose-503`, `diagnose-504`.
4. Collect everything for a colleague: `collect-support-bundle` (no secret values inside).

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Diagnose the cluster as a whole - API server, nodes, system pods, DNS, scheduling and recent warnings | `./scripts/43-troubleshooting/diagnose-cluster.sh` | `scripts\43-troubleshooting\diagnose-cluster.bat` |
| Diagnose a namespace - which workloads are unhealthy, and the first evidence why | `./scripts/43-troubleshooting/diagnose-namespace.sh --namespace demo` | `scripts\43-troubleshooting\diagnose-namespace.bat --namespace demo` |
| Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar | `./scripts/43-troubleshooting/diagnose-deployment.sh --namespace demo --deployment java-api-server` | `scripts\43-troubleshooting\diagnose-deployment.bat --namespace demo --deployment java-api-server` |
| Diagnose one pod - scheduling, containers, exit codes, restarts, readiness and events | `./scripts/43-troubleshooting/diagnose-pod.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde` | `scripts\43-troubleshooting\diagnose-pod.bat --namespace demo --pod java-api-server-7d9c8b6f5d-abcde` |
| Diagnose one Service - selector, matching pods, ready endpoints, ports and policies in the way | `./scripts/43-troubleshooting/diagnose-service.sh --namespace demo --service java-api-server` | `scripts\43-troubleshooting\diagnose-service.bat --namespace demo --service java-api-server` |
| Diagnose name resolution in the cluster - CoreDNS, its Service, and a lookup from a test pod | `./scripts/43-troubleshooting/diagnose-dns.sh --namespace demo` | `scripts\43-troubleshooting\diagnose-dns.bat --namespace demo` |
| Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets | `./scripts/43-troubleshooting/diagnose-ingress-gateway.sh` | `scripts\43-troubleshooting\diagnose-ingress-gateway.bat` |
| Diagnose the service mesh - control plane, injection, gateways, and whether the proxies have current configuration | `./scripts/43-troubleshooting/diagnose-istio.sh` | `scripts\43-troubleshooting\diagnose-istio.bat` |
| Diagnose Keycloak - pods, database, Secrets, health endpoints and its public address | `./scripts/43-troubleshooting/diagnose-keycloak.sh` | `scripts\43-troubleshooting\diagnose-keycloak.bat` |
| Diagnose single sign-on end to end - Keycloak, its public address and certificate, the mesh's token rules and the login proxy | `./scripts/43-troubleshooting/diagnose-sso.sh` | `scripts\43-troubleshooting\diagnose-sso.bat` |
| Collect the reports that someone helping you will ask for - cluster, namespace, errors, events - into one folder, with secrets masked | `./scripts/43-troubleshooting/collect-support-bundle.sh --namespace demo` | `scripts\43-troubleshooting\collect-support-bundle.bat --namespace demo` |
| Write a troubleshooting report of a namespace - every current problem with its evidence, in one document | `./scripts/44-reporting/generate-troubleshooting-report.sh --namespace demo --output-file ./reports/troubleshooting-demo.md` | `scripts\44-reporting\generate-troubleshooting-report.bat --namespace demo --output-file .\reports/troubleshooting-demo.md` |

## 11. Explanation of every command

### `diagnose-cluster`

Diagnose the cluster as a whole - API server, nodes, system pods, DNS, scheduling and recent warnings.

This is the caretaker's morning round: are the lights on (API server), are all buildings open (nodes), does the telephone exchange work (DNS), is anything blocked?

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get --raw=/readyz`
  - `kubectl get nodes -o go-template=<fields>`
  - `kubectl get pods --namespace=kube-system -o go-template=<fields>`
  - `kubectl get deployments --namespace=kube-system --selector=k8s-app=kube-dns -o go-template=<fields>`
  - `kubectl get apiservices -o go-template=<fields>`
  - `kubectl get pods --all-namespaces -o go-template=<fields>`
  - ... and 1 more (see `--help`)
- **Another example:** `./scripts/43-troubleshooting/diagnose-cluster.sh --output markdown --output-file ./reports/cluster-diagnosis.md`

### `diagnose-namespace`

Diagnose a namespace - which workloads are unhealthy, and the first evidence why.

Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix. This script gathers evidence about the problems, explains what it found in plain language and suggests what to check next. It never changes anything.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get namespace <ns> -o jsonpath={.status.phase}`
  - `kubectl get deployments -o go-template=<fields>`
  - `kubectl get pods -o go-template=<fields>`
  - `kubectl get persistentvolumeclaims -o go-template=<fields>`
  - `kubectl get resourcequotas -o go-template=<fields>`
  - `kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>`
- **Another example:** `./scripts/43-troubleshooting/diagnose-namespace.sh --namespace identity --output markdown`

### `diagnose-deployment`

Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar.

A Deployment that is not ready is like a shop counter with no cashier: this script asks, in order, whether a cashier was hired (scheduled), has arrived (image), keeps fainting (crash loop), and has opened the till (ready).

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployment <deployment> -o go-template=<fields>`
  - `kubectl get namespace <ns> -o go-template=<fields>`
  - `kubectl get pods --selector=<sel> -o go-template=<fields>`
  - `kubectl get services -o go-template=<fields>`
  - `kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>`
- **Another example:** `./scripts/43-troubleshooting/diagnose-deployment.sh --namespace demo --deployment grocery-api --output json`

### `diagnose-pod`

Diagnose one pod - scheduling, containers, exit codes, restarts, readiness and events.

Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix. This script gathers evidence about the problems, explains what it found in plain language and suggests what to check next. It never changes anything.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <pod> -o name`
  - `kubectl get pod <pod> -o go-template=<fields>`
  - `kubectl get events --field-selector=involvedObject.name=<pod>,type=Warning -o go-template=<fields>`
- **Another example:** `./scripts/43-troubleshooting/diagnose-pod.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde --output markdown`

### `diagnose-service`

Diagnose one Service - selector, matching pods, ready endpoints, ports and policies in the way.

A Service is the shop's telephone number; the pods are the people who answer. This script checks that the number exists, that it is connected to somebody, and that somebody is at their desk.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get service <service> -o go-template=<fields>`
  - `kubectl get service <service> -o name`
  - `kubectl get pods --selector=<sel> -o name`
  - `kubectl get endpointslices --selector=kubernetes.io/service-name=<service> -o go-template=<fields>`
  - `kubectl get pods --selector=<sel> -o go-template=<fields>`
- **Another example:** `./scripts/43-troubleshooting/diagnose-service.sh --namespace identity --service keycloak --output json`

### `diagnose-dns`

Diagnose name resolution in the cluster - CoreDNS, its Service, and a lookup from a test pod.

Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix. This script gathers evidence about the problems, explains what it found in plain language and suggests what to check next. It never changes anything.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments --namespace=kube-system --selector=k8s-app=kube-dns -o go-template=<fields>`
  - `kubectl get endpointslices --namespace=kube-system --selector=kubernetes.io/service-name=kube-dns -o go-template=<fields>`
  - `kubectl get pods --namespace=kube-system --selector=k8s-app=kube-dns -o go-template=<fields>`
  - `kubectl get pod <from-pod> -o name`
  - `kubectl exec <from-pod> -- nslookup <name>`
- **Another example:** `./scripts/43-troubleshooting/diagnose-dns.sh --namespace demo --name keycloak.identity.svc.cluster.local`

### `diagnose-ingress-gateway`

Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets.

Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix. This script gathers evidence about the problems, explains what it found in plain language and suggests what to check next. It never changes anything.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods --selector=<istio_gateway_selector> -o name`
  - `kubectl get pods --selector=<istio_gateway_selector> -o go-template=<fields>`
  - `kubectl get services --selector=<istio_gateway_selector> -o go-template=<fields>`
  - `kubectl get gateways.networking.istio.io --all-namespaces -o name`
  - `kubectl get gateways.networking.istio.io --all-namespaces -o go-template=<fields>`
  - `kubectl get secrets -o go-template=<fields>`
- **Another example:** `./scripts/43-troubleshooting/diagnose-ingress-gateway.sh --output markdown`

### `diagnose-istio`

Diagnose the service mesh - control plane, injection, gateways, and whether the proxies have current configuration.

Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix. This script gathers evidence about the problems, explains what it found in plain language and suggests what to check next. It never changes anything.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>`
  - `kubectl get mutatingwebhookconfigurations --selector=app=sidecar-injector -o name`
  - `kubectl get pods --namespace=<istio_gateway_namespace> -o go-template=<fields>`
  - `kubectl get events --namespace=<istio_namespace> --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>`
- **Another example:** `./scripts/43-troubleshooting/diagnose-istio.sh --output markdown`

### `diagnose-keycloak`

Diagnose Keycloak - pods, database, Secrets, health endpoints and its public address.

Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix. This script gathers evidence about the problems, explains what it found in plain language and suggests what to check next. It never changes anything.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>`
  - `kubectl get pods --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>`
  - `kubectl get secret keycloak-admin -o name`
  - `kubectl get secret keycloak-db -o name`
  - `kubectl get statefulsets --namespace=<postgres_namespace> --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>`
  - `kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>`
- **Another example:** `./scripts/43-troubleshooting/diagnose-keycloak.sh --output markdown --output-file ./reports/keycloak-diagnosis.md`

### `diagnose-sso`

Diagnose single sign-on end to end - Keycloak, its public address and certificate, the mesh's token rules and the login proxy.

Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix. This script gathers evidence about the problems, explains what it found in plain language and suggests what to check next. It never changes anything.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>`
  - `kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<fields>`
  - `kubectl get secrets --namespace=<istio_gateway_namespace> -o go-template=<fields>`
  - `kubectl get requestauthentications.security.istio.io --all-namespaces -o name`
  - `kubectl get secrets --namespace=<app-namespace> -o go-template=<fields>`
  - `kubectl get deployments --selector=app.kubernetes.io/name=oauth2-proxy -o go-template=<fields>`
- **Another example:** `./scripts/43-troubleshooting/diagnose-sso.sh --app-namespace demo --output markdown`

### `collect-support-bundle`

Collect the reports that someone helping you will ask for - cluster, namespace, errors, events - into one folder, with secrets masked.

Troubleshooting is like a store detective's work: collect the evidence first, then explain what happened, and only then decide what to fix. This script gathers many pieces of information about the problems into one folder.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `mkdir -p <dir>`
  - `toolkit script: get-cluster-info --output text --output-file <dir>/cluster-info.txt [--context=<ctx>]`
  - `toolkit script: diagnose-cluster --output text --output-file <dir>/diagnose-cluster.txt [--context=<ctx>]`
  - `toolkit script: get-nodes --output text --output-file <dir>/nodes.txt [--context=<ctx>]`
  - `toolkit script: diagnose-namespace --namespace <ns> --output text --output-file <dir>/diagnose-namespace.txt [--context=<ctx>]`
  - `toolkit script: get-pods --namespace <ns> --output text --output-file <dir>/pods.txt [--context=<ctx>]`
  - ... and 8 more (see `--help`)
- **Another example:** `./scripts/43-troubleshooting/collect-support-bundle.sh --namespace demo --output-dir /tmp/support`

### `generate-troubleshooting-report`

Write a troubleshooting report of a namespace - every current problem with its evidence, in one document.

A report is like the end-of-day summary for the manager: the important numbers on one page. This script collects information about the reports and writes a report you can save or share.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments -o go-template=<fields>`
  - `kubectl get pods -o go-template=<fields>`
  - `kubectl get persistentvolumeclaims -o go-template=<fields>`
  - `kubectl get endpointslices -o go-template=<fields>`
  - `kubectl get horizontalpodautoscalers -o go-template=<fields>`
  - `kubectl get jobs -o go-template=<fields>`
  - ... and 1 more (see `--help`)
- **Another example:** `./scripts/44-reporting/generate-troubleshooting-report.sh --namespace demo --output html --output-file ./reports/troubleshooting-demo.html`

## 12. Expected output

| Script | What you should see |
|---|---|
| `diagnose-cluster` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `diagnose-namespace` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `diagnose-deployment` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `diagnose-pod` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `diagnose-service` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `diagnose-dns` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `diagnose-ingress-gateway` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `diagnose-istio` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `diagnose-keycloak` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `diagnose-sso` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `collect-support-bundle` | The requested information on standard output. Progress and hints go to standard error. |
| `generate-troubleshooting-report` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/02-cluster/get-cluster-health.sh` - Check the health endpoints of the API server, the nodes and the core add-ons.
- `./scripts/04-namespaces/get-namespace-errors.sh --namespace demo` - Show the warning events and failing containers of one namespace.
- `./scripts/09-errors/summarize-errors.sh --namespace demo` - Count the well-known problems found in events and container states, or list every problem the toolkit can recognise.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Restarting things until it works. | You lose the evidence (logs of the crashed container, events). Look first: `get-previous-logs`. |
| Changing several things at once. | Change one thing, test, then the next. |
| Treating a possible cause as the cause. | Confirm it with the script the diagnosis names. |
| Looking only at the application that reports the error. | A 503 at the gateway is often a pod that is not ready two hops further on. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A pod crashes. | `diagnose-crashloop` |
| A request gets 503. | `diagnose-503` |
| Sign-in fails. | `diagnose-sso` |
| You need help from someone else. | `collect-support-bundle` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Diagnostics do not print secret values, tokens or the contents of mounted secrets.
- A support bundle is still internal information: names, addresses, images, log lines.
- Diagnose scripts never apply a fix by themselves.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/45-cleanup/cleanup-test-pods.sh --namespace demo --dry-run` - Delete the test pods that the toolkit's network, mesh and token tests created.

## 18. Official links

- <https://www.keycloak.org/server/logging>
- <https://istio.io/latest/docs/ops/diagnostic-tools/>
- <https://kubernetes.io/docs/tasks/debug/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/>
- <https://istio.io/latest/docs/ops/common-problems/>
- <https://keda.sh/docs/latest/troubleshooting/>
- <https://kubernetes.io/docs/reference/kubectl/quick-reference/>
- <https://prometheus.io/docs/prometheus/latest/querying/basics/>
- <https://kubernetes.io/docs/concepts/overview/components/>
- <https://kubernetes.io/docs/tasks/debug/debug-cluster/>

---

Next: [Common Errors](34-Common-Errors.md) - Back to the [list of guides](README.md).
