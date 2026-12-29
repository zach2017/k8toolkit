# Helm Command Reference

> Which `helm` commands the scripts run, what a chart, a release and a revision are, and how to roll back.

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

Helm is the package manager for Kubernetes. A **chart** is a package: templates plus default values. Installing a chart creates a **release**. Every upgrade of a release is a new **revision** that you can return to.

## 2. Why it matters

Keycloak, PostgreSQL, Istio or one of the Java applications each consist of many objects. Helm installs them together, remembers what belongs together, and can undo an upgrade that went wrong.

## 3. How it works

The toolkit ships nine charts of its own in `helm/` and installs third-party charts (Istio, KEDA, Prometheus) with exact versions from `config/versions.yaml`. It always uses `helm upgrade --install`, so running an installation twice is safe.

It works with Helm 3 and Helm 4 and picks the right flags for each.

## 4. Grocery store analogy

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go.

## 5. School analogy

Helm is like a classroom setup kit: desks, posters and instructions delivered as one package.

## 6. Architecture diagram

**Application deployments**

```mermaid
flowchart LR
  H["Helm chart java-application"] --> D["Deployment"]
  H --> S["Service"]
  H --> SA["ServiceAccount"]
  H --> CMAP["ConfigMap"]
  H --> NP["NetworkPolicy"]
  D --> RS["ReplicaSet"]
  RS --> P1["Pod 1"]
  RS --> P2["Pod 2"]
  SEC["Secret client-oidc"] -. "mounted as environment" .-> P1
  SEC -.-> P2
  S --> P1
  S --> P2
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `helm` (version 4 is pinned; 3.14 or newer works).
- Permission to create objects in the target namespace.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Check Helm: `check-helm`.
2. Look at what is installed: `list-helm-releases`.
3. Before installing a chart, look at it: `lint-helm-chart`, `template-helm-chart`, `validate-helm-chart`.
4. Install or upgrade with `install-helm-chart` or `upgrade-helm-chart` - always with `--dry-run` first.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check that Helm is installed and new enough | `./scripts/00-prerequisites/check-helm.sh` | `scripts\00-prerequisites\check-helm.bat` |
| List Helm releases with status, chart and app version, including failed and pending ones | `./scripts/16-helm/list-helm-releases.sh --namespace demo` | `scripts\16-helm\list-helm-releases.bat --namespace demo` |
| Show the status, revision, last deployment time and notes of one release | `./scripts/16-helm/get-helm-release-status.sh --namespace demo --release demo-release` | `scripts\16-helm\get-helm-release-status.bat --namespace demo --release demo-release` |
| Show the revisions of a release with status, chart version and description | `./scripts/16-helm/get-helm-release-history.sh --namespace demo --release demo-release` | `scripts\16-helm\get-helm-release-history.bat --namespace demo --release demo-release` |
| Print the values a release was installed with; password-like values are hidden | `./scripts/16-helm/get-helm-release-values.sh --namespace demo --release demo-release` | `scripts\16-helm\get-helm-release-values.bat --namespace demo --release demo-release` |
| Check a local chart for mistakes (helm lint), optionally with values files | `./scripts/16-helm/lint-helm-chart.sh --chart ./helm/java-application` | `scripts\16-helm\lint-helm-chart.bat --chart .\helm/java-application` |
| Render a chart to plain Kubernetes manifests on this computer, without installing anything | `./scripts/16-helm/template-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` | `scripts\16-helm\template-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --values .\helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` |
| Lint a chart, render it and ask the API server to validate the result (server-side dry run) | `./scripts/16-helm/validate-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` | `scripts\16-helm\validate-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --values .\helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` |
| Install a chart as a release (or upgrade it when it already exists), pinned and with a wait | `./scripts/16-helm/install-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` | `scripts\16-helm\install-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --values .\helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0` |
| Upgrade an existing release to a new chart version or new values, pinned and with a wait | `./scripts/16-helm/upgrade-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.1 --rollback-on-failure` | `scripts\16-helm\upgrade-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --values .\helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.1 --rollback-on-failure` |
| Return a release to its previous revision (or to a chosen one) | `./scripts/16-helm/rollback-helm-release.sh --namespace demo --release demo-release --dry-run` | `scripts\16-helm\rollback-helm-release.bat --namespace demo --release demo-release --dry-run` |
| Remove a release and the objects it installed, after confirmation | `./scripts/16-helm/uninstall-helm-release.sh --namespace demo --release demo-release --dry-run` | `scripts\16-helm\uninstall-helm-release.bat --namespace demo --release demo-release --dry-run` |

### Every helm command the toolkit runs

This list is made from the scripts themselves. `<name>` stands for a value you give, `[...]` for an optional part.

### `helm dependency`

Downloads the charts a chart depends on.

Used by 1 script(s). Typical forms:

- `helm dependency update <chart>` - for example in `lint-helm-chart`

### `helm get`

Reads something from a release: its values, its manifest or its notes.

Used by 4 script(s). Typical forms:

- `helm get manifest <release> --namespace=<ns>` - for example in `get-helm-release-status`
- `helm get manifest <release> --namespace=<ns> [--revision=<revision>]` - for example in `get-helm-release-manifest`
- `helm get values <name> --namespace=<ns> -o yaml` - for example in `start-image-upgrade`
- `helm get values <release> --namespace=<ns> [--all] [--revision=<revision>]` - for example in `get-helm-release-values`

### `helm history`

Shows the revisions of a release.

Used by 4 script(s). Typical forms:

- `helm history <name> --namespace=<ns> --max=2 -o yaml` - for example in `rollback-java-application`
- `helm history <release> --namespace=<ns>` - for example in `diagnose-helm`
- `helm history <release> --namespace=<ns> --max=5` - for example in `check-helm-errors`
- `helm history <release> --namespace=<ns> --max=<max>` - for example in `get-helm-release-history`

### `helm lint`

Checks a chart for mistakes.

Used by 2 script(s). Typical forms:

- `helm lint <chart> [--values=<_>] [--set=<_>]` - for example in `validate-helm-chart`
- `helm lint <chart> [--values=<_>] [--strict]` - for example in `lint-helm-chart`

### `helm list`

Lists releases.

Used by 29 script(s). Typical forms:

- `helm list --namespace=<namespace> --filter=^<release>$ --no-headers` - for example in `get-argocd-status` and 19 more
- `helm list --all-namespaces --filter=istio --no-headers` - for example in `detect-istio-installation` and 1 more
- `helm list --all-namespaces --filter=keda --no-headers` - for example in `detect-keda-installation` and 1 more
- `helm list --all-namespaces --no-headers` - for example in `get-optional-components`
- `helm list --failed --short [--all-namespaces] [--namespace=<ns>]` - for example in `check-helm-errors`

### `helm package`

Packs a chart folder into an archive.

Used by 1 script(s). Typical forms:

- `helm package <chart> --destination=<output-dir> [--version=<chart-version>] [--app-version=<app-version>] [--dependency-update]` - for example in `package-helm-chart`

### `helm pull`

Downloads a chart archive.

Used by 1 script(s). Typical forms:

- `helm pull <chart> --version=<chart-version> --destination=<output-dir> [--untar]` - for example in `download-helm-chart`

### `helm repo`

Adds, lists, updates or removes chart repositories on this computer.

Used by 5 script(s). Typical forms:

- `helm repo update <repo_name>` - for example in `add-istio-repository` and 1 more
- `helm repo list` - for example in `list-helm-repositories`
- `helm repo remove <name>` - for example in `remove-helm-repository`
- `helm repo update [<name>]` - for example in `update-helm-repositories`

### `helm rollback`

Returns a release to an earlier revision.

Used by 1 script(s). Typical forms:

- `helm rollback <release> [<to-revision>] --namespace=<ns> --dry-run` - for example in `rollback-helm-release`
- `helm rollback <release> [<to-revision>] --namespace=<ns> --dry-run=server` - for example in `rollback-helm-release`
- `helm rollback <release> [<to-revision>] --namespace=<ns> [--wait] --timeout=<timeout>s` - for example in `rollback-helm-release`

### `helm search`

Searches chart repositories.

Used by 3 script(s). Typical forms:

- `helm search hub <search> --max-col-width=60` - for example in `search-helm-chart`
- `helm search repo <chart> --versions --max-col-width=50` - for example in `get-helm-chart-versions`
- `helm search repo <repo_name>/<chart> --versions --max-col-width=60` - for example in `get-istio-chart-versions`
- `helm search repo <search> [--versions] --max-col-width=60` - for example in `search-helm-chart`

### `helm show`

Shows the default values or the description of a chart.

Used by 1 script(s). Typical forms:

- `helm show values <chart> [--version=<chart-version>]` - for example in `get-helm-default-values`

### `helm status`

Shows the state of one release.

Used by 38 script(s). Typical forms:

- `helm status <release> --namespace=<namespace>` - for example in `upgrade-argocd` and 9 more
- `helm status <release> --namespace=<ns>` - for example in `check-helm-errors` and 7 more
- `helm status <name> --namespace=<ns>` - for example in `check-image-upgrade-prerequisites` and 3 more
- `helm status <name>-candidate --namespace=<ns>` - for example in `promote-image-upgrade` and 2 more
- `helm status <release> --namespace=<istio_namespace>` - for example in `configure-kiali` and 2 more

### `helm template`

Renders a chart on this computer without talking to the cluster.

Used by 3 script(s). Typical forms:

- `helm template <release> <chart> --namespace=<ns> [--version=<chart-version>] [--values=<_>] [--set=<_>] --no-hooks [--include-crds]` - for example in `diff-helm-release`
- `helm template <release> <chart> --namespace=<ns> [--version=<chart-version>] [--values=<_>] [--set=<_>] --output-dir=<tmp>/rendered` - for example in `validate-helm-chart`
- `helm template <release> <chart> --namespace=<ns> [--version=<chart-version>] [--values=<_>] [--set=<_>] [--dependency-update] [--include-crds]` - for example in `template-helm-chart`

### `helm test`

Runs the test pods of a release.

Used by 1 script(s). Typical forms:

- `helm test <release> --namespace=<ns> --timeout=<timeout>s [--logs]` - for example in `test-helm-release`

### `helm uninstall`

Removes a release and the objects it created. Asks for `--yes`.

Used by 33 script(s). Typical forms:

- `helm uninstall <release> --namespace <namespace> --wait` - for example in `uninstall-argocd` and 9 more
- `helm uninstall <release> --namespace <ns> --wait` - for example in `uninstall-gateway-config` and 8 more
- `helm uninstall <release> --namespace <monitoring_namespace> --wait` - for example in `uninstall-grafana` and 3 more
- `helm uninstall <release> --namespace <istio_namespace> --wait` - for example in `uninstall-istio-base` and 2 more
- `helm uninstall <name>-candidate --namespace=<ns> --wait --timeout=<timeout>s` - for example in `promote-image-upgrade` and 1 more

### `helm upgrade`

Installs a chart, or upgrades the release when it exists (`upgrade --install`). The toolkit always pins the chart version and waits until the workload is ready.

Used by 61 script(s). Typical forms:

- `helm upgrade --install <pinned argocd chart from config/versions.yaml> --wait` - for example in `install-argocd` and 1 more
- `helm upgrade --install <pinned external_secrets chart from config/versions.yaml> --wait` - for example in `install-external-secrets` and 1 more
- `helm upgrade --install <pinned istio chart from config/versions.yaml> --wait` - for example in `install-istio-base` and 1 more
- `helm upgrade --install <pinned istio_gateway chart from config/versions.yaml> --wait` - for example in `install-istio-gateway` and 1 more
- `helm upgrade --install <pinned jenkins chart from config/versions.yaml> --wait` - for example in `install-jenkins` and 1 more

### `helm version`

Prints the version of Helm.

Used by 3 script(s). Typical forms:

- `helm version --short` - for example in `check-helm` and 2 more

## 11. Explanation of every command

### `check-helm`

Check that Helm is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: Helm is the package manager used to install components and applications. It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `helm version --short`
- **Another example:** `./scripts/00-prerequisites/check-helm.sh --output json`

### `list-helm-releases`

List Helm releases with status, chart and app version, including failed and pending ones.

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. This script lists the Helm releases that exist right now.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `helm list [--all] [--all-namespaces] [--namespace=<ns>] [--filter=<filter>] --time-format=2006-01-02T15:04:05Z07:00`
- **Another example:** `./scripts/16-helm/list-helm-releases.sh --all-namespaces`

### `get-helm-release-status`

Show the status, revision, last deployment time and notes of one release.

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. This script reads the current Helm releases and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `helm status <release> --namespace=<ns>`
  - `helm get manifest <release> --namespace=<ns>`
  - `kubectl get -f <tmp>/release-manifest.yaml`
- **Another example:** `./scripts/16-helm/get-helm-release-status.sh --namespace keycloak --release keycloak --show-resources`

### `get-helm-release-history`

Show the revisions of a release with status, chart version and description.

Every install, upgrade and rollback of a release is one line in its logbook. The logbook tells you what changed when, which version was running before, and which revision to return to when an upgrade goes wrong.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `helm history <release> --namespace=<ns> --max=<max>`
- **Another example:** `./scripts/16-helm/get-helm-release-history.sh --namespace keycloak --release keycloak --max 5`

### `get-helm-release-values`

Print the values a release was installed with; password-like values are hidden.

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. This script reads the current Helm releases and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `helm get values <release> --namespace=<ns> [--all] [--revision=<revision>]`
- **Another example:** `./scripts/16-helm/get-helm-release-values.sh --namespace keycloak --release keycloak --all --output-file ./output/keycloak-values.yaml`

### `lint-helm-chart`

Check a local chart for mistakes (helm lint), optionally with values files.

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. This script proofreads the Helm releases for mistakes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `helm dependency update <chart>`
  - `helm lint <chart> [--values=<_>] [--strict]`
- **Another example:** `./scripts/16-helm/lint-helm-chart.sh --chart ./helm/keycloak --values ./helm/keycloak/values-kind.yaml --strict`

### `template-helm-chart`

Render a chart to plain Kubernetes manifests on this computer, without installing anything.

A chart is a recipe with blanks; values fill in the blanks. This script bakes nothing - it only shows you the finished recipe card, so you can read exactly what Helm would send to the cluster.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `helm template <release> <chart> --namespace=<ns> [--version=<chart-version>] [--values=<_>] [--set=<_>] [--dependency-update] [--include-crds]`
- **Another example:** `./scripts/16-helm/template-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0 --output-file ./output/rendered.yaml`

### `validate-helm-chart`

Lint a chart, render it and ask the API server to validate the result (server-side dry run).

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. This script checks the Helm releases against the rules before anything is applied.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `helm lint <chart> [--values=<_>] [--set=<_>]`
  - `helm template <release> <chart> --namespace=<ns> [--version=<chart-version>] [--values=<_>] [--set=<_>] --output-dir=<tmp>/rendered`
  - `kubectl apply --dry-run=server --recursive -f <tmp>/rendered`
- **Another example:** `./scripts/16-helm/validate-helm-chart.sh --namespace keycloak --release keycloak --chart ./helm/keycloak --output json`

### `install-helm-chart`

Install a chart as a release (or upgrade it when it already exists), pinned and with a wait.

Installing a chart is like setting up a new counter from a kit: Helm unpacks the kit, fills in your choices (values) and puts every piece in place. Helm remembers the result as a 'release', so the same kit can later be upgraded or removed as one unit.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm upgrade --install <release> <chart> --namespace <ns> [--version <chart-version>] --wait`
- **Another example:** `./scripts/16-helm/install-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0 --dry-run`

### `upgrade-helm-chart`

Upgrade an existing release to a new chart version or new values, pinned and with a wait.

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. This script moves the Helm releases to the pinned version with Helm.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm status <release> --namespace=<ns>`
  - `helm upgrade --install <release> <chart> --namespace <ns> [--version <chart-version>] --wait`
- **Another example:** `./scripts/16-helm/upgrade-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --set replicaCount=3 --reuse-values --dry-run`

### `rollback-helm-release`

Return a release to its previous revision (or to a chosen one).

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. This script goes back to an earlier version of the Helm releases.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm status <release> --namespace=<ns>`
  - `helm rollback <release> [<to-revision>] --namespace=<ns> --dry-run`
  - `helm rollback <release> [<to-revision>] --namespace=<ns> --dry-run=server`
  - `helm rollback <release> [<to-revision>] --namespace=<ns> [--wait] --timeout=<timeout>s`
- **Another example:** `./scripts/16-helm/rollback-helm-release.sh --namespace demo --release demo-release --to-revision 2 --yes`

### `uninstall-helm-release`

Remove a release and the objects it installed, after confirmation.

Helm is like a store setup package: one box that contains the shelves, the signs and the instructions, installed in one go. This script removes the Helm releases from the cluster after asking for confirmation.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **What it runs for you:**
  - `helm uninstall <release> --namespace=<ns> --keep-history --dry-run`
  - `helm uninstall <release> --namespace=<ns> --keep-history --wait --timeout=<timeout>s`
  - `helm uninstall <release> --namespace <ns> --wait`
- **Another example:** `./scripts/16-helm/uninstall-helm-release.sh --namespace demo --release demo-release --yes`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-helm` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `list-helm-releases` | The requested information on standard output. Progress and hints go to standard error. |
| `get-helm-release-status` | The requested information on standard output. Progress and hints go to standard error. |
| `get-helm-release-history` | The requested information on standard output. Progress and hints go to standard error. |
| `get-helm-release-values` | The requested information on standard output. Progress and hints go to standard error. |
| `lint-helm-chart` | The requested information on standard output. Progress and hints go to standard error. |
| `template-helm-chart` | The requested information on standard output. Progress and hints go to standard error. |
| `validate-helm-chart` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `install-helm-chart` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `upgrade-helm-chart` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `rollback-helm-release` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `uninstall-helm-release` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/16-helm/get-helm-release-status.sh --namespace demo --release demo-release` - Show the status, revision, last deployment time and notes of one release.
- `./scripts/16-helm/check-helm-errors.sh --all-namespaces` - Find releases that are failed or stuck and explain how to recover.
- `./scripts/16-helm/test-helm-release.sh --namespace demo --release demo-release` - Run the test hooks of a release (the pods in the chart's tests folder).

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Installing a chart without a version. | Then you get whatever is newest that day. The toolkit always pins the version. |
| Putting passwords into a values file. | Values are stored in the release. Use `existingSecret`-style values that name a Secret. |
| Changing objects of a release with `kubectl`. | The next upgrade reverts it. Change values and upgrade. |
| Uninstalling to "fix" a failed upgrade. | Use `rollback-helm-release`; uninstalling can delete data. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A release is stuck in pending-upgrade. | `check-helm-errors` |
| An upgrade failed. | `diagnose-helm` |
| You want to see what an upgrade would change. | `diff-helm-release` |
| A chart does not render. | `lint-helm-chart` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- `get-helm-release-values` masks values that look like secrets.
- Chart repositories are only added when you start a script that says so.
- Uninstalling asks for `--yes` and never deletes volumes or namespaces by itself.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/16-helm/uninstall-helm-release.sh --namespace demo --release demo-release --dry-run` - Remove a release and the objects it installed, after confirmation.

## 18. Official links

- <https://helm.sh/docs/helm/helm_upgrade/>
- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>
- <https://helm.sh/docs/>
- <https://helm.sh/docs/topics/charts/>
- <https://helm.sh/docs/chart_best_practices/>
- <https://helm.sh/docs/faq/troubleshooting/>

---

Next: [Docker Guide](13-Docker-Guide.md) - Back to the [list of guides](README.md).
