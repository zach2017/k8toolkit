# Tool Installation

> Which programs the toolkit needs, which versions, and how to check them without installing anything by accident.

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

The toolkit does not replace `kubectl`, `helm`, `docker` or `az`. It calls them. So those programs must be on your computer, in versions that fit your cluster.

## 2. Why it matters

A `kubectl` that is too old or too new for the cluster gives strange errors. A missing tool in the middle of an installation leaves things half done. Checking first is cheap.

## 3. How it works

`check-prerequisites` looks for every tool, reads its version and compares it with the versions pinned in `config/versions.yaml`. It reports PASS, WARN or FAIL per tool and tells you where the official download is.

The toolkit **never installs software by itself**. `install-local-tool` shows the official instructions for your operating system. It only installs something when you add `--run` and then answer yes.

## 4. Grocery store analogy

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything.

## 5. School analogy

Before a lesson can start, the classroom needs chairs, a board and markers. Prerequisites are the tools that must be in place first.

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

- Permission to install programs on your computer (or someone who does it for you).
- Internet access for the downloads, or an internal software source.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Run `check-prerequisites` and read the list.
2. For every missing tool run `install-local-tool` with `--tool NAME`: it shows the official steps for your system.
3. Install the tool the way your organisation allows.
4. Run `check-prerequisites` again, then `check-version-compatibility`.
5. For the Java applications add a JDK 25: `check-java`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check the required tools, their versions and (optionally) access to the cluster | `./scripts/00-prerequisites/check-prerequisites.sh` | `scripts\00-prerequisites\check-prerequisites.bat` |
| List every tool the toolkit can use, with installed version, minimum version and status | `./scripts/00-prerequisites/get-tool-versions.sh` | `scripts\00-prerequisites\get-tool-versions.bat` |
| Check that kubectl is installed and new enough | `./scripts/00-prerequisites/check-kubectl.sh` | `scripts\00-prerequisites\check-kubectl.bat` |
| Check that Helm is installed and new enough | `./scripts/00-prerequisites/check-helm.sh` | `scripts\00-prerequisites\check-helm.bat` |
| Check that Docker is installed and new enough | `./scripts/00-prerequisites/check-docker.sh` | `scripts\00-prerequisites\check-docker.bat` |
| Check that Java is installed and new enough | `./scripts/00-prerequisites/check-java.sh` | `scripts\00-prerequisites\check-java.bat` |
| Check that the installed tools and the cluster fit the pinned, tested versions | `./scripts/00-prerequisites/check-version-compatibility.sh` | `scripts\00-prerequisites\check-version-compatibility.bat` |
| Show the official installation commands for a tool, or run the package manager after you confirm | `./scripts/00-prerequisites/install-local-tool.sh --tool kubectl` | `scripts\00-prerequisites\install-local-tool.bat --tool kubectl` |
| Write a full report of tools, versions, system resources and cluster access | `./scripts/00-prerequisites/generate-prerequisite-report.sh` | `scripts\00-prerequisites\generate-prerequisite-report.bat` |

## 11. Explanation of every command

### `check-prerequisites`

Check the required tools, their versions and (optionally) access to the cluster.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl get --raw=/readyz`
- **Another example:** `./scripts/00-prerequisites/check-prerequisites.sh --output json`

### `get-tool-versions`

List every tool the toolkit can use, with installed version, minimum version and status.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script reads the current required tools and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/get-tool-versions.sh --output json`

### `check-kubectl`

Check that kubectl is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: kubectl is the Kubernetes command-line client; every cluster script uses it. It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl version --client`
- **Another example:** `./scripts/00-prerequisites/check-kubectl.sh --output json`

### `check-helm`

Check that Helm is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: Helm is the package manager used to install components and applications. It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `helm version --short`
- **Another example:** `./scripts/00-prerequisites/check-helm.sh --output json`

### `check-docker`

Check that Docker is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: Docker is used to build, tag, push and load container images. It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker info --format {{.ServerVersion}}`
- **Another example:** `./scripts/00-prerequisites/check-docker.sh --output json`

### `check-java`

Check that Java is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: Java is the JDK used to build and run the demonstration applications (Java 25). It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/check-java.sh --output json`

### `check-version-compatibility`

Check that the installed tools and the cluster fit the pinned, tested versions.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get crd gateways.gateway.networking.k8s.io`
  - `kubectl get crd gateways.gateway.networking.k8s.io -o jsonpath={.metadata.annotations.gateway\.networking\.k8s\.io/bundle-version}`
- **Another example:** `./scripts/00-prerequisites/check-version-compatibility.sh --output json`

### `install-local-tool`

Show the official installation commands for a tool, or run the package manager after you confirm.

Before a grocery store can open, someone has to bring in the tills. This script tells you where to get one missing tool from its official source. It only installs something when you add --run and then answer yes - software is never installed silently.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/install-local-tool.sh --tool helm --run`

### `generate-prerequisite-report`

Write a full report of tools, versions, system resources and cluster access.

A report is like the end-of-day summary for the manager: the important numbers on one page. This script collects information about the reports and writes a report you can save or share.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl get --raw=/readyz`
- **Another example:** `./scripts/00-prerequisites/generate-prerequisite-report.sh --output json`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-prerequisites` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-tool-versions` | One row per tool. STATUS is OK, TOO-OLD, MISSING (required tool absent) or NOT-INSTALLED (optional tool absent). |
| `check-kubectl` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-helm` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-docker` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-java` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-version-compatibility` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `install-local-tool` | The requested information on standard output. Progress and hints go to standard error. |
| `generate-prerequisite-report` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/00-prerequisites/check-prerequisites.sh` - Check the required tools, their versions and (optionally) access to the cluster.
- `./scripts/00-prerequisites/check-version-compatibility.sh` - Check that the installed tools and the cluster fit the pinned, tested versions.
- `./scripts/00-prerequisites/get-tool-versions.sh` - List every tool the toolkit can use, with installed version, minimum version and status.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Installing the newest version of everything. | Use the versions in `config/versions.yaml`: they were checked against each other. |
| Using a `kubectl` far from the cluster version. | Stay within one minor version of the cluster. |
| Installing tools from an unknown site. | Use the official links that `install-local-tool` prints, and compare checksums. |
| Expecting Docker inside a restricted server. | Build images elsewhere and push them to a registry; see the air-gap guide. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A tool is installed but not found. | `check-operating-system` |
| Versions do not fit each other. | `check-version-compatibility` |
| Docker is installed but does not answer. | `check-docker` |
| PowerShell is too old. | `check-powershell` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Download tools only from their official source and verify the checksum.
- The toolkit never changes your PATH, your shell profile or system settings.
- Keep tools up to date: old clients miss security fixes.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Nothing is created in the cluster. Tools you installed yourself are removed with your operating system's package manager.

## 18. Official links

- <https://adoptium.net/temurin/releases/>
- <https://docs.docker.com/get-started/get-docker/>
- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>

---

Next: [Configuration Profiles](04-Configuration-Profiles.md) - Back to the [list of guides](README.md).
