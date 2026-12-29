# Istio Installation

> Install the service mesh in three checked steps - base, control plane, gateway - and add your applications to it.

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

Istio is a service mesh. It puts a small proxy, the **sidecar**, next to every application container. The proxies encrypt traffic between pods, apply rules, and count every request - without changes to the applications.

## 2. Why it matters

Encryption between services, fine-grained rules about who may call whom, and traffic numbers for every service are hard to build into each application. A mesh gives them to all applications at once.

## 3. How it works

The installation has three Helm charts: `base` (the new object kinds), `istiod` (the control plane that hands out certificates and rules) and `gateway` (the entrance for traffic from outside).

A namespace joins the mesh by a label. New pods in it then get a sidecar automatically; existing pods get one at their next restart.

## 4. Grocery store analogy

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments.

## 5. School analogy

Istio is like the hallway security system of a school: it guides everyone between rooms and checks badges on the way.

## 6. Architecture diagram

**Istio installation**

```mermaid
flowchart TB
  A["1. install-istio-base"] -->|"custom resource definitions"| B["2. install-istiod"]
  B -->|"control plane in istio-system"| C["3. install-istio-gateway"]
  C -->|"gateway in istio-ingress"| D["4. enable-sidecar-injection"]
  D -->|"label on the namespace"| E["5. restart-injected-deployment"]
  E --> F["Pods now have a sidecar"]
  V["verify-istio-base, verify-istiod, verify-istio-gateway"] -. "check after each step" .-> B
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` and `helm`; cluster administrator rights (Istio adds cluster-wide object kinds).
- A cluster version that the pinned Istio version supports (`check-istio-prerequisites`).
- On AKS: check whether Azure already manages Istio.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Look first: `detect-istio-installation`. If Istio is already there, do not install a second one.
2. Check the cluster: `check-istio-prerequisites`.
3. Step 1: `install-istio-base`, then `verify-istio-base`.
4. Step 2: `install-istiod`, then `verify-istiod`.
5. Step 3: `install-istio-gateway`, then `verify-istio-gateway`.
6. Add a namespace: `enable-sidecar-injection`, then `restart-injected-deployment` and `verify-sidecars`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `ISTIO_NAMESPACE` | `istio-system` | Namespace of the control plane. |
| `ISTIO_GATEWAY_NAMESPACE` | `istio-ingress` | Namespace of the ingress gateway. |
| `ISTIO_GATEWAY_NAME` | `demo-gateway` | Release and Service name of the gateway. |
| `ISTIO_GATEWAY_SELECTOR` | `istio=ingressgateway` | Label that Gateway objects use to pick the gateway pods. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Find out whether Istio is installed, by whom (Helm or the AKS add-on) and in which mode | `./scripts/20-istio/detect-istio-installation.sh` | `scripts\20-istio\detect-istio-installation.bat` |
| Check that this cluster and this computer are ready for a self-managed Istio installation | `./scripts/20-istio/check-istio-prerequisites.sh` | `scripts\20-istio\check-istio-prerequisites.bat` |
| Stage 1 of the Istio installation: install the base chart (CRDs and cluster-wide resources) | `./scripts/20-istio/install-istio-base.sh --dry-run` | `scripts\20-istio\install-istio-base.bat --dry-run` |
| Stage 2 of the Istio installation: install the control plane (istiod) | `./scripts/20-istio/install-istiod.sh --dry-run` | `scripts\20-istio\install-istiod.bat --dry-run` |
| Stage 3 of the Istio installation: install the ingress gateway (the front door of the mesh) | `./scripts/20-istio/install-istio-gateway.sh --dry-run` | `scripts\20-istio\install-istio-gateway.bat --dry-run` |
| Label a namespace so that new pods in it get an Istio sidecar | `./scripts/20-istio/enable-sidecar-injection.sh --namespace demo --dry-run` | `scripts\20-istio\enable-sidecar-injection.bat --namespace demo --dry-run` |
| Restart the Deployments of a namespace (or one of them) so that their pods are created again with a sidecar | `./scripts/20-istio/restart-injected-deployment.sh --namespace demo --deployment grocery-api --dry-run` | `scripts\20-istio\restart-injected-deployment.bat --namespace demo --deployment grocery-api --dry-run` |
| Show a one-page health summary of the mesh - control plane, gateways, CRDs, injection and proxies | `./scripts/20-istio/get-istio-status.sh` | `scripts\20-istio\get-istio-status.bat` |
| Show the Istio version of the control plane, the gateways and this computer's istioctl | `./scripts/20-istio/get-istio-version.sh` | `scripts\20-istio\get-istio-version.bat` |
| Run Istio's configuration analyzer to find mistakes in routing and security resources | `./scripts/20-istio/analyze-istio.sh --namespace demo` | `scripts\20-istio\analyze-istio.bat --namespace demo` |
| Show whether every proxy has received the latest configuration from istiod (SYNCED or STALE) | `./scripts/20-istio/get-istio-proxy-status.sh` | `scripts\20-istio\get-istio-proxy-status.bat` |

## 11. Explanation of every command

### `detect-istio-installation`

Find out whether Istio is installed, by whom (Helm or the AKS add-on) and in which mode.

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script works with Istio components.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get namespace aks-istio-system -o name`
  - `helm list --all-namespaces --filter=istio --no-headers`
  - `kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>`
  - `kubectl get customresourcedefinitions -o name`
  - `kubectl get namespaces -o go-template=<fields>`
  - `kubectl get daemonsets --all-namespaces --selector=app=ztunnel -o name`
- **Another example:** `./scripts/20-istio/detect-istio-installation.sh --output json`

### `check-istio-prerequisites`

Check that this cluster and this computer are ready for a self-managed Istio installation.

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script inspects the Istio components and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get --raw=/version`
  - `kubectl auth can-i create customresourcedefinitions.apiextensions.k8s.io`
  - `kubectl auth can-i create mutatingwebhookconfigurations.admissionregistration.k8s.io`
  - `kubectl get nodes -o go-template=<fields>`
- **Another example:** `./scripts/20-istio/check-istio-prerequisites.sh --output json`

### `install-istio-base`

Stage 1 of the Istio installation: install the base chart (CRDs and cluster-wide resources).

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script installs the pinned version of the Istio components with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl create namespace <istio_namespace> --dry-run=client -o yaml | kubectl apply -f -`
  - `helm upgrade --install <pinned istio chart from config/versions.yaml> --wait`
- **Another example:** `./scripts/20-istio/install-istio-base.sh`

### `install-istiod`

Stage 2 of the Istio installation: install the control plane (istiod).

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script installs the pinned version of the Istio components with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get customresourcedefinition virtualservices.networking.istio.io -o name`
  - `helm upgrade --install <pinned istiod chart from config/versions.yaml> --wait [--set=revision=<revision>]`
- **Another example:** `./scripts/20-istio/install-istiod.sh`

### `install-istio-gateway`

Stage 3 of the Istio installation: install the ingress gateway (the front door of the mesh).

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script installs the pinned version of the Istio components with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get deployments --namespace=<istio_namespace> --selector=app=istiod -o name`
  - `kubectl create namespace <istio_gateway_namespace> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl label namespace <istio_gateway_namespace> istio.io/rev=<revision> istio-injection- --overwrite (adds --dry-run=server with --dry-run)`
  - `kubectl label namespace <istio_gateway_namespace> istio-injection=enabled --overwrite (adds --dry-run=server with --dry-run)`
  - `helm upgrade --install <pinned istio_gateway chart from config/versions.yaml> --wait`
- **Another example:** `./scripts/20-istio/install-istio-gateway.sh`

### `enable-sidecar-injection`

Label a namespace so that new pods in it get an Istio sidecar.

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script switches a feature on for the Istio components.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get namespace <ns> -o go-template=<fields>`
  - `kubectl get namespace aks-istio-system -o name`
  - `kubectl label namespace <ns> istio.io/rev=<revision> istio-injection- --overwrite (adds --dry-run=server with --dry-run)`
  - `kubectl label namespace <ns> istio-injection=enabled istio.io/rev- --overwrite (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/20-istio/enable-sidecar-injection.sh --namespace demo`

### `restart-injected-deployment`

Restart the Deployments of a namespace (or one of them) so that their pods are created again with a sidecar.

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script replaces the running copies one at a time with fresh ones.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get namespace <ns> -o go-template=<fields>`
  - `kubectl rollout restart deployment/<deployment>`
  - `kubectl rollout status deployment/<deployment> --timeout=<timeout>s`
  - `kubectl rollout restart deployment`
- **Another example:** `./scripts/20-istio/restart-injected-deployment.sh --namespace demo --deployment grocery-api`

### `get-istio-status`

Show a one-page health summary of the mesh - control plane, gateways, CRDs, injection and proxies.

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script reads the current Istio components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>`
  - `kubectl get deployments --all-namespaces --selector=app=istiod -o name`
  - `kubectl get pods --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o go-template=<fields>`
  - `kubectl get events --namespace=<istio_namespace> -o go-template=<fields>`
- **Another example:** `./scripts/20-istio/get-istio-status.sh --output json`

### `get-istio-version`

Show the Istio version of the control plane, the gateways and this computer's istioctl.

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script reads the current Istio components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>`
  - `kubectl get pods --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o go-template=<fields>`
  - `helm list --all-namespaces --filter=istio --no-headers`
- **Another example:** `./scripts/20-istio/get-istio-version.sh --output json`

### `analyze-istio`

Run Istio's configuration analyzer to find mistakes in routing and security resources.

The analyzer is a spell checker for mesh configuration: it reads your routes and policies and points at lines that cannot work, such as a route to a Service that does not exist.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `istioctl analyze --all-namespaces [--revision=<revision>]`
  - `istioctl analyze --namespace=<ns> [--revision=<revision>]`
- **Another example:** `./scripts/20-istio/analyze-istio.sh --all-namespaces`

### `get-istio-proxy-status`

Show whether every proxy has received the latest configuration from istiod (SYNCED or STALE).

istiod is the head office that sends every doorman (proxy) the current rule book. This shows which doormen have the newest edition.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `istioctl proxy-status <pod>.<ns>`
  - `istioctl proxy-status`
- **Another example:** `./scripts/20-istio/get-istio-proxy-status.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde`

## 12. Expected output

| Script | What you should see |
|---|---|
| `detect-istio-installation` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-istio-prerequisites` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `install-istio-base` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `install-istiod` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `install-istio-gateway` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `enable-sidecar-injection` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `restart-injected-deployment` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-istio-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-istio-version` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `analyze-istio` | The requested information on standard output. Progress and hints go to standard error. |
| `get-istio-proxy-status` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/20-istio/verify-istio-base.sh` - Verify stage 1 - the Istio base release is deployed and every Istio CRD is established.
- `./scripts/20-istio/verify-istiod.sh` - Verify stage 2 - istiod is running, its Service has endpoints and its admission webhooks exist.
- `./scripts/20-istio/verify-istio-gateway.sh` - Verify stage 3 - the ingress gateway pods are ready and the Service has an address.
- `./scripts/20-istio/verify-sidecars.sh --namespace demo` - Verify that every running pod of a namespace has a ready sidecar proxy.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Installing Istio next to an existing or managed one. | `detect-istio-installation` tells you. Two control planes fight over the same pods. |
| Labelling a namespace and expecting running pods to change. | Sidecars are added when a pod starts. Restart the workloads. |
| Mixing sidecar mode and ambient mode by accident. | This toolkit uses sidecar mode. Do not add ambient labels to the same namespaces. |
| Skipping the verify steps. | Each step builds on the one before. A broken base makes every later error confusing. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| istiod does not become ready. | `diagnose-istio` |
| Pods have no sidecar. | `diagnose-sidecar` |
| The gateway has no address. | `diagnose-istio-gateway` |
| Istio reports configuration problems. | `analyze-istio` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Istio changes how every pod in a labelled namespace communicates. Install it in a test cluster first.
- The gateway is the front door: publish only the hosts you mean to publish.
- Keep Istio within its supported versions; old versions get no security fixes.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Uninstall in the reverse order. `uninstall-istio-base` removes the Istio object kinds and with them every Istio object in the cluster - it asks twice.

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/20-istio/uninstall-istio-gateway.sh --dry-run` - Remove the ingress gateway release (the Gateway resources and routes are kept).
- `./scripts/20-istio/uninstall-istiod.sh --dry-run` - Remove the Istio control plane release (running sidecars keep their last configuration).
- `./scripts/20-istio/uninstall-istio-base.sh --dry-run` - Remove the Istio base release. The CRDs (and with them all Istio resources) are kept unless --delete-crds is given.

## 18. Official links

- <https://istio.io/latest/docs/setup/additional-setup/sidecar-injection/>
- <https://istio.io/latest/docs/setup/install/helm/>
- <https://istio.io/latest/docs/setup/upgrade/helm/>
- <https://istio.io/latest/docs/releases/supported-releases/>
- <https://learn.microsoft.com/azure/aks/istio-about>

---

Next: [Istio Routing](16-Istio-Routing.md) - Back to the [list of guides](README.md).
