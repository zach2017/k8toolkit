# Cleanup Guide

> Remove what a demonstration created - and only that - with a preview and a clear yes.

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

Cleaning up means removing what you no longer need. The danger is removing too much. So the toolkit keeps a list of what each demonstration created, and cleanup works from that list.

## 2. Why it matters

A forgotten load balancer costs money. A forgotten test pod with broad rights is a risk. But a cleanup that also deletes a colleague's namespace is much worse than both.

## 3. How it works

Every installation by a demonstration is written into an **inventory** (`get-deployment-inventory`): which demonstration, which release, which namespace. Objects created directly carry a label with the demonstration's name.

`cleanup-demo` removes the entries of one demonstration in the demonstration namespace. Shared platform parts (Istio, KEDA, Keycloak, monitoring) are kept unless you add `--include-platform`. The namespace is kept unless you add `--delete-namespace`, and even then only if the toolkit created it.

## 4. Grocery store analogy

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining.

## 5. School analogy

A demonstration is like a guided tour of the school for new students: the same steps, in order, with someone explaining.

## 6. Architecture diagram

**Namespace organization**

```mermaid
flowchart TB
  subgraph C["Cluster"]
    subgraph SYS["kube-system (protected)"]
      DNS["CoreDNS"]
    end
    subgraph IS["istio-system"]
      ISTIOD["istiod"]
    end
    subgraph IG["istio-ingress"]
      GW["Ingress gateway"]
    end
    subgraph ID["identity"]
      KC["Keycloak"]
    end
    subgraph DB["database"]
      PG[("PostgreSQL")]
    end
    subgraph DEMO["demo"]
      APPS["Java applications"]
    end
    subgraph MON["monitoring"]
      PROM["Prometheus and Grafana"]
    end
    subgraph KEDA["keda"]
      KO["KEDA operator"]
    end
  end
  GW --> APPS
  APPS --> KC
  KC --> PG
  PROM -. "scrapes" .-> APPS
  KO -. "scales" .-> APPS
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` and `helm` with the right to delete in the namespace.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Look at what exists: `get-deployment-inventory`.
2. Preview: `cleanup-demo` with `--demo NAME --dry-run`.
3. Do it: the same command with `--yes`.
4. Small leftovers: `cleanup-test-pods`, `cleanup-load-tests`, `cleanup-demo-hosts`.
5. Everything of the complete demonstration: `cleanup-complete-demo`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `PROTECTED_NAMESPACES` | `default,kube-system,kube-public,kube-node-lease,istio-system,aks-istio-system,gatekeeper-system,calico-system,tigera-operator` | Namespaces that are never deleted or cleaned. |
| `PROTECTED_CONTEXTS` | `*prod*,*production*` | Contexts in which destructive scripts refuse to run. |
| `DEMO_NAMESPACE` | `demo` | Namespace of the demonstration. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Show what this toolkit has installed in the current cluster, and for which demonstration | `./scripts/45-cleanup/get-deployment-inventory.sh` | `scripts\45-cleanup\get-deployment-inventory.bat` |
| Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests | `./scripts/45-cleanup/cleanup-demo.sh --namespace demo --demo complete --dry-run` | `scripts\45-cleanup\cleanup-demo.bat --namespace demo --demo complete --dry-run` |
| Remove what the complete demonstration installed - by default only in the demonstration namespace | `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo --dry-run` | `scripts\46-demos\cleanup-complete-demo.bat --namespace demo --dry-run` |
| Delete the test pods that the toolkit's network, mesh and token tests created | `./scripts/45-cleanup/cleanup-test-pods.sh --namespace demo --dry-run` | `scripts\45-cleanup\cleanup-test-pods.bat --namespace demo --dry-run` |
| Delete every load test Job that start-load-test created in a namespace | `./scripts/45-cleanup/cleanup-load-tests.sh --namespace demo --dry-run` | `scripts\45-cleanup\cleanup-load-tests.bat --namespace demo --dry-run` |
| Show the hosts-file lines of the demonstration, so that you can remove them yourself (nothing is changed) | `./scripts/45-cleanup/cleanup-demo-hosts.sh` | `scripts\45-cleanup\cleanup-demo-hosts.bat` |
| Remove a release and the objects it installed, after confirmation | `./scripts/16-helm/uninstall-helm-release.sh --namespace demo --release demo-release --dry-run` | `scripts\16-helm\uninstall-helm-release.bat --namespace demo --release demo-release --dry-run` |
| Delete a namespace and everything in it, after an explicit confirmation | `./scripts/04-namespaces/delete-namespace.sh --namespace demo --dry-run` | `scripts\04-namespaces\delete-namespace.bat --namespace demo --dry-run` |

## 11. Explanation of every command

### `get-deployment-inventory`

Show what this toolkit has installed in the current cluster, and for which demonstration.

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. This script reads the current demonstration steps and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **Another example:** `./scripts/45-cleanup/get-deployment-inventory.sh --demo complete`

### `cleanup-demo`

Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests.

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. This script removes only what a demonstration created.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **What it runs for you:**
  - `toolkit script: stop-load-test --namespace <ns> [--context=<ctx>] [--dry-run]`
  - `toolkit script: cleanup-load-tests --namespace <ns> --yes [--context=<ctx>] [--dry-run]`
  - `toolkit script: cleanup-test-pods --namespace <ns> --yes [--context=<ctx>] [--dry-run]`
  - `helm status <_v> --namespace=<_k>`
  - `helm uninstall <_v> --namespace <_k> --wait`
  - `kubectl delete deployments,statefulsets,jobs,cronjobs,services,configmaps,serviceaccounts,roles,rolebindings,horizontalpodautoscalers,poddisruptionbudgets,networkpolicies --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found --wait=false (adds --dry-run=server with --dry-run)`
  - ... and 6 more (see `--help`)
- **Another example:** `./scripts/45-cleanup/cleanup-demo.sh --namespace demo --demo keda`

### `cleanup-complete-demo`

Remove what the complete demonstration installed - by default only in the demonstration namespace.

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. This script removes only what a demonstration created.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **What it runs for you:**
  - `toolkit script: cleanup-demo --namespace <ns> --demo complete [--include-platform] [--delete-namespace] [--yes] [--dry-run]`
- **Another example:** `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo`

### `cleanup-test-pods`

Delete the test pods that the toolkit's network, mesh and token tests created.

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. This script removes only what a demonstration created.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get pods --selector=tk.toolkit/test-pod=true -o go-template=<fields>`
  - `kubectl delete pods --selector=tk.toolkit/test-pod=true --wait=false (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/45-cleanup/cleanup-test-pods.sh --namespace demo --yes`

### `cleanup-load-tests`

Delete every load test Job that start-load-test created in a namespace.

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. This script removes only what a demonstration created.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get jobs --selector=tk.toolkit/load-test=true -o go-template=<fields>`
  - `kubectl delete jobs --selector=tk.toolkit/load-test=true --cascade=foreground --wait=false (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/45-cleanup/cleanup-load-tests.sh --namespace demo --yes`

### `cleanup-demo-hosts`

Show the hosts-file lines of the demonstration, so that you can remove them yourself (nothing is changed).

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. This script removes only what a demonstration created.

- **Kind of operation:** reads only

### `uninstall-helm-release`

Remove a release and the objects it installed, after confirmation.

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. This script removes the Helm releases from the cluster after asking for confirmation.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **What it runs for you:**
  - `helm uninstall <release> --namespace=<ns> --keep-history --dry-run`
  - `helm uninstall <release> --namespace=<ns> --keep-history --wait --timeout=<timeout>s`
  - `helm uninstall <release> --namespace <ns> --wait`
- **Another example:** `./scripts/16-helm/uninstall-helm-release.sh --namespace demo --release demo-release --yes`

### `delete-namespace`

Delete a namespace and everything in it, after an explicit confirmation.

A namespace is like one department of the store. Deleting it closes the whole department: every employee, shelf, phone number and record in it is removed. This cannot be undone, so the script counts what is inside, refuses protected system namespaces and makes you type the name before it continues.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get namespace <namespace> -o name`
  - `kubectl get pods --namespace=<namespace> -o go-template=<fields>`
  - `kubectl get persistentvolumeclaims --namespace=<namespace> -o go-template=<fields>`
  - `kubectl get secrets --namespace=<namespace> --field-selector=type=helm.sh/release.v1 -o go-template=<fields>`
  - `kubectl delete namespace <namespace> [--wait=false] (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/04-namespaces/delete-namespace.sh --namespace demo --yes`

## 12. Expected output

| Script | What you should see |
|---|---|
| `get-deployment-inventory` | The requested information on standard output. Progress and hints go to standard error. |
| `cleanup-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `cleanup-complete-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `cleanup-test-pods` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `cleanup-load-tests` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `cleanup-demo-hosts` | The requested information on standard output. Progress and hints go to standard error. |
| `uninstall-helm-release` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `delete-namespace` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/45-cleanup/get-deployment-inventory.sh` - Show what this toolkit has installed in the current cluster, and for which demonstration.
- `./scripts/16-helm/list-helm-releases.sh --namespace demo` - List Helm releases with status, chart and app version, including failed and pending ones.
- `./scripts/04-namespaces/get-namespace-resources.sh --namespace demo` - List the workloads, services, configuration and storage objects in a namespace.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Deleting the namespace as a shortcut. | It also deletes what others put there, and volumes with data. Use `cleanup-demo`. |
| Cleaning up in the wrong context. | The script prints the context first and refuses protected contexts. Read that line. |
| Expecting cleanup to delete data volumes. | Volumes and databases are kept. Deleting them is a separate, confirmed step. |
| Removing Istio while applications still use it. | Remove the applications and their routes first, then the mesh. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A namespace hangs in Terminating. | `diagnose-namespace` |
| A release cannot be uninstalled. | `diagnose-helm` |
| A volume is left behind. | `get-persistent-volume-claims` |
| You are not sure what is left. | `get-deployment-inventory` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Cleanup removes only what the selected demonstration owns, unless you explicitly ask for more.
- System namespaces and the namespaces in PROTECTED_NAMESPACES are never deleted.
- Deleting a namespace, a volume, a database, a realm or a Secret always needs `--yes`.
- A dry run that cannot be done by the server is shown as "PREVIEW ONLY", never claimed as a real dry run.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/45-cleanup/cleanup-demo.sh --namespace demo --demo complete --dry-run` - Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests.
- `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo --dry-run` - Remove what the complete demonstration installed - by default only in the demonstration namespace.

## 18. Official links

- <https://helm.sh/docs/helm/helm_uninstall/>
- <https://kubernetes.io/docs/concepts/architecture/garbage-collection/>
- <https://kubernetes.io/docs/concepts/overview/>
- <https://istio.io/latest/docs/setup/getting-started/>
- <https://www.keycloak.org/getting-started/getting-started-kube>
- <https://helm.sh/docs/>
- <https://helm.sh/docs/topics/charts/>
- <https://helm.sh/docs/chart_best_practices/>
- <https://helm.sh/docs/faq/troubleshooting/>
- <https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/>

---

Next: [Architecture Diagrams](39-Architecture-Diagrams.md) - Back to the [list of guides](README.md).
