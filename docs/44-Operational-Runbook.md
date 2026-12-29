# Operational Runbook

> The routine work of running the platform: daily checks, weekly checks, and what to do for the usual requests.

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

A runbook is the list of things an operator does regularly, and the steps for the requests that come again and again: restart this, scale that, a certificate is about to expire, a user cannot log in.

## 2. Why it matters

Routine work that lives in one person's head stops when that person is on holiday. Written down, anyone on the team can do it the same way.

## 3. How it works

**Every day:** is the cluster healthy, is anything failing, did anything restart? **Every week:** certificates, versions, capacity, backups. **On request:** the standard changes below, each with a preview first.

Reports can be written as Markdown or HTML and kept as a record: what the platform looked like before and after a change.

## 4. Grocery store analogy

A report is like the end-of-day summary for the manager: the important numbers on one page.

## 5. School analogy

A report is like the end-of-term summary for the principal: the important facts on one page.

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

- `kubectl` and `helm`; rights that fit your role (reading for the checks, more for the changes).

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Daily: `get-cluster-health`, `get-recent-errors`, `get-unhealthy-pods`.
2. Weekly: `check-certificate-expiration`, `check-version-compatibility`, `get-cluster-capacity`, `validate-backup` on the newest backup.
3. Restart safely: `restart-deployment`. Scale: `scale-deployment`. Roll back: `rollback-deployment` or `rollback-helm-release`.
4. A new version of a service: `list-images` and `compare-images` to see where you are, then `upgrade-image`; back with `rollback-image-upgrade` (see [46-Image-List-and-Upgrades.md](46-Image-List-and-Upgrades.md)).
5. Node maintenance: `cordon-node`, `drain-node`, later `uncordon-node`.
6. A user cannot sign in: `get-keycloak-user`, `get-keycloak-events`.
7. Keep a record: `generate-full-platform-report`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `DEFAULT_TIMEOUT` | `300` | How long change scripts wait for a rollout. |
| `OUTPUT_FORMAT` | `table` | Default output format of reports. |
| `PROTECTED_CONTEXTS` | `*prod*,*production*` | Contexts in which destructive scripts refuse to run. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check the health endpoints of the API server, the nodes and the core add-ons | `./scripts/02-cluster/get-cluster-health.sh` | `scripts\02-cluster\get-cluster-health.bat` |
| Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts) | `./scripts/09-errors/get-recent-errors.sh --namespace demo` | `scripts\09-errors\get-recent-errors.bat --namespace demo` |
| List pods that are not healthy (not Running or Succeeded, or Running but not Ready) | `./scripts/07-pods/get-unhealthy-pods.sh --namespace demo` | `scripts\07-pods\get-unhealthy-pods.bat --namespace demo` |
| Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates | `./scripts/38-certificates/check-certificate-expiration.sh --namespace istio-ingress` | `scripts\38-certificates\check-certificate-expiration.bat --namespace istio-ingress` |
| List CPU, memory and pod capacity of every node, and what is left for workloads | `./scripts/02-cluster/get-cluster-capacity.sh` | `scripts\02-cluster\get-cluster-capacity.bat` |
| Restart every pod of a Deployment one after another (rolling restart) | `./scripts/06-deployments/restart-deployment.sh --namespace demo --name grocery-api` | `scripts\06-deployments\restart-deployment.bat --namespace demo --name grocery-api` |
| Set the number of replicas of a Deployment | `./scripts/06-deployments/scale-deployment.sh --namespace demo --name grocery-api --replicas 3` | `scripts\06-deployments\scale-deployment.bat --namespace demo --name grocery-api --replicas 3` |
| Return a Deployment to its previous revision (or to a chosen one) | `./scripts/06-deployments/rollback-deployment.sh --namespace demo --name grocery-api` | `scripts\06-deployments\rollback-deployment.bat --namespace demo --name grocery-api` |
| Compare the image list with the cluster - does every service run the version the list says? | `./scripts/49-image-upgrades/compare-images.sh` | `scripts\49-image-upgrades\compare-images.bat` |
| Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails | `./scripts/49-image-upgrades/upgrade-image.sh --name java-api-server --tag 1.0.1 --dry-run` | `scripts\49-image-upgrades\upgrade-image.bat --name java-api-server --tag 1.0.1 --dry-run` |
| Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished | `./scripts/49-image-upgrades/rollback-image-upgrade.sh --name java-api-server --dry-run` | `scripts\49-image-upgrades\rollback-image-upgrade.bat --name java-api-server --dry-run` |
| Safely move pods off a node for maintenance, respecting PodDisruptionBudgets | `./scripts/05-nodes/drain-node.sh --node worker-1 --dry-run` | `scripts\05-nodes\drain-node.bat --node worker-1 --dry-run` |
| List the latest stored sign-in events of a realm (logins, failed logins, token errors) | `./scripts/25-keycloak-realms/get-keycloak-events.sh` | `scripts\25-keycloak-realms\get-keycloak-events.bat` |
| Replace the value of one key of a Secret with a new value from a file, a hidden prompt or a random generator | `./scripts/14-secrets/rotate-secret.sh --namespace demo --name demo-credentials --key password --value-file ./secrets/new-password.txt` | `scripts\14-secrets\rotate-secret.bat --namespace demo --name demo-credentials --key password --value-file .\secrets/new-password.txt` |
| Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA | `./scripts/44-reporting/generate-full-platform-report.sh --namespace demo` | `scripts\44-reporting\generate-full-platform-report.bat --namespace demo` |

## 11. Explanation of every command

### `get-cluster-health`

Check the health endpoints of the API server, the nodes and the core add-ons.

A cluster is like the whole grocery store: many departments working together under one roof. This script reads the current cluster parts and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get --raw=/readyz`
  - `kubectl get --raw=/livez`
  - `kubectl get nodes -o go-template=<fields>`
  - `kubectl get apiservices -o go-template=<fields>`
  - `kubectl get deployments --all-namespaces -o go-template=<fields>`
  - `kubectl get pods --all-namespaces -o go-template=<fields>`
- **Another example:** `./scripts/02-cluster/get-cluster-health.sh --output json`

### `get-recent-errors`

Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts).

Errors are the incident reports of the store: something went wrong and somebody wrote down what they saw. This script reads the current errors and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>`
  - `kubectl get pods -o go-template=<fields>`
- **Another example:** `./scripts/09-errors/get-recent-errors.sh --namespace demo --since 2h --output json`

### `get-unhealthy-pods`

List pods that are not healthy (not Running or Succeeded, or Running but not Ready).

A pod is like one employee at a workstation: the place where the work actually happens. This script reads the current pods and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/07-pods/get-unhealthy-pods.sh --namespace demo --output json`

### `check-certificate-expiration`

Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates.

A certificate is like a staff badge printed by head office: it proves who you are, and it has an expiry date. This script inspects the certificates and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get customresourcedefinition certificates.cert-manager.io -o name`
  - `kubectl get certificates.cert-manager.io -o go-template=<fields>`
- **Another example:** `./scripts/38-certificates/check-certificate-expiration.sh --namespace demo --min-days 60 --output json`

### `get-cluster-capacity`

List CPU, memory and pod capacity of every node, and what is left for workloads.

A node is like one work area of the store with its own counters and power outlets; employees (pods) are placed on it. This script reads the current nodes and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get nodes [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/02-cluster/get-cluster-capacity.sh --output json`

### `restart-deployment`

Restart every pod of a Deployment one after another (rolling restart).

A Deployment is like the staffing plan for one counter: it says how many employees should be working and which uniform (image) they wear. This script replaces the running copies one at a time with fresh ones.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl rollout restart deployment/<name>`
  - `kubectl rollout status deployment/<name> --timeout=<timeout>s`
- **Another example:** `./scripts/06-deployments/restart-deployment.sh --namespace demo --name grocery-api --dry-run`

### `scale-deployment`

Set the number of replicas of a Deployment.

A Deployment is like the staffing plan for one counter: it says how many employees should be working and which uniform (image) they wear. This script changes how many copies are running.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get horizontalpodautoscalers -o go-template=<fields>`
  - `kubectl get scaledobject.keda.sh <name> -o name`
  - `kubectl scale deployment/<name> --replicas=<replicas> (adds --dry-run=server with --dry-run)`
  - `kubectl rollout status deployment/<name> --timeout=<timeout>s`
- **Another example:** `./scripts/06-deployments/scale-deployment.sh --namespace demo --name grocery-api --replicas 3 --dry-run`

### `rollback-deployment`

Return a Deployment to its previous revision (or to a chosen one).

A Deployment is like the staffing plan for one counter: it says how many employees should be working and which uniform (image) they wear. This script goes back to an earlier version of the deployments.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl rollout undo deployment/<name> [--to-revision=<to-revision>] (adds --dry-run=server with --dry-run)`
  - `kubectl rollout status deployment/<name> --timeout=<timeout>s`
- **Another example:** `./scripts/06-deployments/rollback-deployment.sh --namespace demo --name grocery-api --dry-run`

### `compare-images`

Compare the image list with the cluster - does every service run the version the list says?

Stock-taking: the stock book says what should stand on the shelf, the shelf shows what stands there. This script lays both side by side and marks every line that differs.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `The image list (config/images.yaml or --image-list) is read; no tool is started for that.`
  - `kubectl get deployments --all-namespaces -o go-template=<name, containers, images>   (with --namespace: only that namespace)`
  - `kubectl get pods --all-namespaces -o go-template=<workload, containers, images>`
- **Another example:** `./scripts/49-image-upgrades/compare-images.sh --namespace demo`

### `upgrade-image`

Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails.

The store wants new till software. It does not switch every till at once. It opens one extra lane with the new software, lets a staff member try it, then sends one of ten customers there, then half, then all - and watches. If anything looks wrong, everybody goes back to the old lane, which never closed. Only when the new lane has proven itself are the other tills updated and the extra lane closed.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `toolkit script: check-image-upgrade-prerequisites --name <name> --namespace <ns> --from-pod <from-pod> [--image-list=<image-list>] [--skip-http-tests]`
  - `toolkit script: start-image-upgrade --name <name> --tag <tag> --namespace <ns> [--replicas=<replicas>] [--timeout=<timeout>] [--image-list=<image-list>]`
  - `toolkit script: test-image-candidate --name <name> --namespace <ns> --from-pod <from-pod> --max-time <max-time> [--image-list=<image-list>] [--skip-http-tests]`
  - `toolkit script: rollback-image-upgrade --name <name> --namespace <ns> --drain-seconds 0 [--image-list=<image-list>]`
  - `toolkit script: shift-image-traffic --name <name> --steps <steps> --pause <pause> --max-error-rate <max-error-rate> --namespace <ns> [--image-list=<image-list>]`
  - `toolkit script: rollback-image-upgrade --name <name> --namespace <ns> --drain-seconds <drain-seconds> [--image-list=<image-list>]`
  - ... and 1 more (see `--help`)
- **Another example:** `./scripts/49-image-upgrades/upgrade-image.sh --name java-api-server --tag 1.0.1`

### `rollback-image-upgrade`

Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished.

Everybody back to the old checkout lane - it never closed, so nobody has to wait. If the temporary lane is gone already, going back means opening a lane with the previous software once more and moving the customers over.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `The image list (config/images.yaml or --image-list) is read; no tool is started for that.`
  - `kubectl get deployment <name> -o go-template=<wanted and Ready pods, image>`
  - `helm status <name>-candidate --namespace=<ns>`
  - `kubectl get deployment <name>-candidate -o go-template=<wanted and Ready pods, image>`
  - `kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<routes to the service>`
  - `kubectl patch virtualservices.networking.istio.io <route> --namespace=<its namespace> --type=json --patch-file=<destinations and weights>   (adds --dry-run=server with --dry-run)`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/49-image-upgrades/rollback-image-upgrade.sh --name java-api-server`

### `drain-node`

Safely move pods off a node for maintenance, respecting PodDisruptionBudgets.

A node is like one work area of the store. Draining it politely asks everyone working there to move to another area so the floor can be repaired. A staffing rule (a PodDisruptionBudget) can say 'never fewer than two cashiers at once'; the drain obeys such rules and waits instead of breaking them. Notes left on a desk (emptyDir data) do not move with the person.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get node <node> -o name`
  - `kubectl get pods --all-namespaces --field-selector=spec.nodeName=<node> -o go-template=<fields>`
  - `kubectl get poddisruptionbudgets --all-namespaces -o go-template=<fields>`
  - `kubectl drain <node> [--ignore-daemonsets] [--delete-emptydir-data] [--force] [--grace-period=<grace-period>] --timeout=<timeout>s (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/05-nodes/drain-node.sh --node worker-1 --timeout 10m --yes`

### `get-keycloak-events`

List the latest stored sign-in events of a realm (logins, failed logins, token errors).

Events are the visitor log of the ID office: who came to which counter, when, and who was turned away and why.

- **Kind of operation:** reads only
- **Another example:** `./scripts/25-keycloak-realms/get-keycloak-events.sh --limit 100 --output json`

### `rotate-secret`

Replace the value of one key of a Secret with a new value from a file, a hidden prompt or a random generator.

Rotating a secret is changing the lock on the drawer: you put in a new key and take the old one out of use. Remember that everyone who used the old key - the application, the database - must be given the new one, or they are locked out.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret <name> -o name`
  - `kubectl get secret <name> -o go-template=<fields>`
  - `kubectl patch secret <name> --type=merge --patch-file=<tmp>/secret-patch.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/14-secrets/rotate-secret.sh --namespace demo --name demo-credentials --key api-key --generate 40 --dry-run`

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
| `get-cluster-health` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-recent-errors` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-unhealthy-pods` | A table with one row per item. Columns: NAMESPACE, NAME, READY, STATUS, RESTARTS, NODE, IP, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `check-certificate-expiration` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-cluster-capacity` | A table with one row per item. Columns: NODE, CPU, CPU-ALLOCATABLE, MEMORY, MEMORY-ALLOCATABLE, PODS, EPHEMERAL-STORAGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `restart-deployment` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `scale-deployment` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `rollback-deployment` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `compare-images` | The requested information on standard output. Progress and hints go to standard error. |
| `upgrade-image` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `rollback-image-upgrade` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `drain-node` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-keycloak-events` | The requested information on standard output. Progress and hints go to standard error. |
| `rotate-secret` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `generate-full-platform-report` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/02-cluster/get-cluster-health.sh` - Check the health endpoints of the API server, the nodes and the core add-ons.
- `./scripts/09-errors/get-recent-errors.sh --namespace demo` - Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts).
- `./scripts/44-reporting/generate-cluster-health-report.sh --output-file ./reports/cluster-health.md` - Write a health report of the whole cluster - nodes, system components, workloads and warnings.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Making a change without a record. | Save a report before and after: `--output html --output-file`. |
| Draining a node by force. | `drain-node` respects PodDisruptionBudgets and does not delete local data. If it stops, read why. |
| Restarting Keycloak at peak time. | Sessions may be lost. Plan it, and run more than one replica. |
| Fixing by hand what a chart owns. | Change the values and upgrade, so that the fix survives. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| Something broke after a change. | `rollback-helm-release` |
| A node misbehaves. | `diagnose-node` |
| Users report errors. | `get-recent-errors` |
| A user cannot sign in. | `diagnose-sso` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Every change script prints the target context and namespace first. Read them.
- Use your own account, so that the audit log shows who did what.
- Rotate secrets and certificates on a schedule, not only after an incident.
- Draining never bypasses PodDisruptionBudgets automatically.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Routine checks leave nothing behind. Reports are files where you saved them.

## 18. Official links

- <https://www.keycloak.org/docs/latest/server_admin/#auditing-and-events>
- <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-back-a-deployment>
- <https://kubernetes.io/docs/concepts/overview/components/>
- <https://kubernetes.io/docs/tasks/debug/debug-cluster/>
- <https://kubernetes.io/docs/reference/using-api/health-checks/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/>
- <https://kubernetes.io/docs/reference/kubectl/generated/kubectl_events/>
- <https://kubernetes.io/docs/concepts/workloads/pods/>
- <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/>

---

Next: [Hands-On Labs](45-Hands-On-Labs.md) - Back to the [list of guides](README.md).
