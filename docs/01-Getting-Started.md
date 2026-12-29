# Getting Started

> Check your tools, choose a profile, look at your cluster and run the first demonstration.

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

This toolkit is a large set of small scripts for Kubernetes. Each script does one job: list pods, install Keycloak, test a login. There is a version for Linux and macOS (`.sh`) and one for Windows (`.bat`).

On top of Kubernetes it covers Istio (a service mesh), Keycloak (sign-in), KEDA (autoscaling), mutual TLS, and seven small Java 25 Spring Boot applications that show how the parts work together.

## 2. Why it matters

A real platform has many parts, and each part has its own commands. It is easy to forget one flag or one step. A script that does one job, explains itself and can be previewed first makes the work repeatable and safe.

## 3. How it works

You start a script. It reads your settings, checks its arguments, and then calls the real tools - `kubectl`, `helm`, `docker`, `az` - for you. It prints what it found or did, and ends with an exit code that tells a program whether it worked.

Every script has the same options: `--help` explains it, `--dry-run` previews a change, `--yes` confirms a deletion, `--output json` gives data for other programs.

## 4. Grocery store analogy

A toolkit is like the drawer of tools behind the customer service desk: each tool does one job.

## 5. School analogy

A toolkit is like the supply cupboard in a school office: each item has one use.

## 6. Architecture diagram

**How a script of this toolkit works**

```mermaid
flowchart LR
  U["You"] -->|"Linux, macOS"| SH["task.sh"]
  U -->|"Windows"| BAT["task.bat"]
  BAT --> PS["task.ps1"]
  SH --> LB["lib/bash"]
  PS --> LP["lib/powershell"]
  LB --> T["kubectl, helm, docker, az"]
  LP --> T
  T --> K["Kubernetes cluster"]
  R["registry/*.yaml"] -->|"tools/generate.py"| SH
  R -->|"tools/generate.py"| PS
  R -->|"tools/generate.py"| IDX["SCRIPT-INDEX"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- A computer with Linux, macOS or Windows.
- `kubectl`, and for most platform tasks `helm`. Docker to build images.
- A cluster you may experiment with: Kind, Docker Desktop, or a test cluster.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Unpack the toolkit into any folder. Paths with spaces are fine.
2. Check your tools: `check-prerequisites`.
3. Create your first profile: `initialize-config`. It copies an example file such as `config/kind.env.example` to `config/kind.env`.
4. Look at the settings: `display-config`.
5. Check the cluster: `check-cluster-access`.
6. Run the smallest demonstration: `run-basic-demo` with `--dry-run` first, then without.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `PLATFORM` | `generic` | Which kind of cluster the profile is for: kind, docker-desktop, aks, generic. |
| `KUBE_CONTEXT` | `(empty)` | The kubeconfig context to use. Empty means the current one. |
| `DEMO_NAMESPACE` | `demo` | Namespace for the demonstration applications. |
| `DEFAULT_TIMEOUT` | `300` | How many seconds a script waits for the cluster. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check the required tools, their versions and (optionally) access to the cluster | `./scripts/00-prerequisites/check-prerequisites.sh` | `scripts\00-prerequisites\check-prerequisites.bat` |
| Create your own profile files (config/NAME.env) from the examples | `./scripts/01-configuration/initialize-config.sh` | `scripts\01-configuration\initialize-config.bat` |
| Show every effective setting with its value and where the value came from | `./scripts/01-configuration/display-config.sh` | `scripts\01-configuration\display-config.bat` |
| Check that the cluster answers, who you are signed in as, and that basic reads work | `./scripts/00-prerequisites/check-cluster-access.sh --namespace demo` | `scripts\00-prerequisites\check-cluster-access.bat --namespace demo` |
| List the scripts of the toolkit with their purpose - all of them or one category | `./scripts/42-testing/list-scripts.sh --category pods` | `scripts\42-testing\list-scripts.bat --category pods` |
| Find scripts by words in their name or purpose | `./scripts/42-testing/search-scripts.sh --text certificate` | `scripts\42-testing\search-scripts.bat --text certificate` |
| Show the help of any script without knowing its folder | `./scripts/42-testing/get-script-help.sh --name get-pods` | `scripts\42-testing\get-script-help.bat --name get-pods` |
| Run the smallest demonstration - check the cluster, create the namespace and deploy the public home page | `./scripts/46-demos/run-basic-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-basic-demo.bat --namespace demo --profile kind --dry-run` |

## 11. Explanation of every command

### `check-prerequisites`

Check the required tools, their versions and (optionally) access to the cluster.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl get --raw=/readyz`
- **Another example:** `./scripts/00-prerequisites/check-prerequisites.sh --output json`

### `initialize-config`

Create your own profile files (config/NAME.env) from the examples.

A configuration profile is like the opening-day checklist for one store. The toolkit ships example checklists; this script makes your own copies so you can fill in your store's details. Your copies are ignored by Git, so they are never committed by accident.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/01-configuration/initialize-config.sh --name aks`

### `display-config`

Show every effective setting with its value and where the value came from.

A configuration profile is like the opening-day checklist for one particular store: which doors, which tills, which opening hours. This script shows the settings currently in effect.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/01-configuration/display-config.sh --output json`

### `check-cluster-access`

Check that the cluster answers, who you are signed in as, and that basic reads work.

A cluster is like the whole grocery store: many departments working together under one roof. This script inspects the cluster parts and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get --raw=/readyz`
  - `kubectl auth whoami -o jsonpath={.status.userInfo.username}`
  - `kubectl auth can-i list namespaces`
  - `kubectl auth can-i list pods`
- **Another example:** `./scripts/00-prerequisites/check-cluster-access.sh --namespace demo --output json`

### `list-scripts`

List the scripts of the toolkit with their purpose - all of them or one category.

The index at the back of a cookbook: every recipe with one line about what it makes, grouped by chapter.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/list-scripts.sh --category 24`

### `search-scripts`

Find scripts by words in their name or purpose.

Tests are like the opening checklist: try every till and every door before customers arrive. This script looks through the tests for the text you give it.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/search-scripts.sh --text "client secret"`

### `get-script-help`

Show the help of any script without knowing its folder.

Tests are like the opening checklist: try every till and every door before customers arrive. This script reads the current tests and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/get-script-help.sh --name install-keycloak --examples`

### `run-basic-demo`

Run the smallest demonstration - check the cluster, create the namespace and deploy the public home page.

The smallest possible shop: one counter, one sign above the door. If this works, the building (the cluster), the delivery of goods (images) and the shop window (the Service) are all in order. Everything else builds on it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `step prerequisites: check-prerequisites --for core`
  - `step context: check-cluster-connectivity`
  - `step cluster: get-cluster-info`
  - `step namespace: create-namespace --namespace <ns>`
  - `step build-home: build-java-docker-image --name java-home --tag <tag> --build-mode <build-mode>`
  - `step push-home: push-java-docker-image --name java-home --tag <tag>`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-basic-demo.sh --namespace demo --profile kind`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-prerequisites` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `initialize-config` | The requested information on standard output. Progress and hints go to standard error. |
| `display-config` | The requested information on standard output. Progress and hints go to standard error. |
| `check-cluster-access` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `list-scripts` | The requested information on standard output. Progress and hints go to standard error. |
| `search-scripts` | The requested information on standard output. Progress and hints go to standard error. |
| `get-script-help` | The requested information on standard output. Progress and hints go to standard error. |
| `run-basic-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/00-prerequisites/check-prerequisites.sh` - Check the required tools, their versions and (optionally) access to the cluster.
- `./scripts/01-configuration/validate-config.sh` - Check the effective configuration for missing or invalid values.
- `./scripts/00-prerequisites/check-cluster-access.sh --namespace demo` - Check that the cluster answers, who you are signed in as, and that basic reads work.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Running a script against the wrong cluster. | Every script prints the context first. Name it yourself with `--context`, or set KUBE_CONTEXT in the profile. |
| Editing a file in `scripts/` by hand. | Scripts are generated. Change `registry/*.yaml` and run `generate-script-index`. |
| Skipping `--dry-run` for a change you do not know. | Preview first. A dry run asks the API server to check the change without storing it. |
| Looking for one big "do everything" script. | There are orchestration scripts (`run-complete-demo`), but they only call the small ones in order. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A script says a tool is missing (exit code 3). | `check-prerequisites` |
| The cluster does not answer (exit code 4). | `check-cluster-connectivity` |
| You do not know which script to use. | `search-scripts` |
| A profile seems to be ignored. | `validate-config` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Scripts never install software or change your computer by themselves.
- Secret values are never printed, and never belong on a command line.
- Deleting always asks for `--yes`; system namespaces are protected.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/45-cleanup/cleanup-demo.sh --namespace demo --demo complete --dry-run` - Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests.
- `./scripts/45-cleanup/get-deployment-inventory.sh` - Show what this toolkit has installed in the current cluster, and for which demonstration.

## 18. Official links

- <https://kubernetes.io/docs/tutorials/kubernetes-basics/>
- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>
- <https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/>
- <https://www.shellcheck.net/wiki/Home>
- <https://bats-core.readthedocs.io/en/stable/>
- <https://pester.dev/docs/quick-start>
- <https://helm.sh/docs/helm/helm_lint/>
- <https://playwright.dev/docs/intro>
- <https://kubernetes.io/docs/concepts/overview/>

---

Next: [Kubernetes Basics](02-Kubernetes-Basics.md) - Back to the [list of guides](README.md).
