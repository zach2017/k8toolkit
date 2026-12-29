# Linux and macOS Guide

> How to run the `.sh` scripts: which shell, which tools, and what is different on macOS.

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

On Linux and macOS every task is a Bash script: `scripts/CATEGORY/task.sh`. The scripts work with the Bash that ships with macOS (version 3.2) and with any newer Bash.

## 2. Why it matters

The same command should give the same result on a laptop, a build server and a jump host. The scripts avoid features that only one system has, so you do not have to care.

## 3. How it works

A script finds its own folder, loads the shared library in `lib/bash` and runs. It does not care which folder you are in or whether the path has spaces.

macOS has older and slightly different basic tools than Linux (for example `sed`, `date`, `base64`). The library hides those differences.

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

- Bash 3.2 or newer (already there on Linux and macOS).
- `kubectl`; `helm` for platform tasks.
- Optional helpers: `jq` for nicer JSON, `curl`, `openssl`.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Unpack the toolkit. If the scripts lost their execute bit, restore it: `chmod +x scripts/*/*.sh examples/*/*.sh`.
2. Run `check-operating-system`, then `check-prerequisites`.
3. Optional: add the toolkit to your PATH yourself - the toolkit never does that for you.
4. Try `get-script-help` with `--name get-pods`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Show the operating system, CPU architecture and shell, and say whether the combination is supported | `./scripts/00-prerequisites/check-operating-system.sh` | `scripts\00-prerequisites\check-operating-system.bat` |
| Check the required tools, their versions and (optionally) access to the cluster | `./scripts/00-prerequisites/check-prerequisites.sh` | `scripts\00-prerequisites\check-prerequisites.bat` |
| Check that jq is installed and new enough | `./scripts/00-prerequisites/check-jq.sh` | `scripts\00-prerequisites\check-jq.bat` |
| Check that curl is installed and new enough | `./scripts/00-prerequisites/check-curl.sh` | `scripts\00-prerequisites\check-curl.bat` |
| Check that OpenSSL is installed and new enough | `./scripts/00-prerequisites/check-openssl.sh` | `scripts\00-prerequisites\check-openssl.bat` |
| Show the help of any script without knowing its folder | `./scripts/42-testing/get-script-help.sh --name get-pods` | `scripts\42-testing\get-script-help.bat --name get-pods` |
| Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster | `./scripts/42-testing/run-unit-tests.sh` | `scripts\42-testing\run-unit-tests.bat` |

## 11. Explanation of every command

### `check-operating-system`

Show the operating system, CPU architecture and shell, and say whether the combination is supported.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/check-operating-system.sh --output json`

### `check-prerequisites`

Check the required tools, their versions and (optionally) access to the cluster.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl get --raw=/readyz`
- **Another example:** `./scripts/00-prerequisites/check-prerequisites.sh --output json`

### `check-jq`

Check that jq is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: jq is the JSON processor used by the Bash scripts for Keycloak, Prometheus and report output (PowerShell does not need it). It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/check-jq.sh --output json`

### `check-curl`

Check that curl is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: curl is used for HTTP checks and for the Keycloak and Prometheus APIs. It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/check-curl.sh --output json`

### `check-openssl`

Check that OpenSSL is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: OpenSSL is used to create and inspect certificates for the TLS and mTLS demonstrations. It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/check-openssl.sh --output json`

### `get-script-help`

Show the help of any script without knowing its folder.

Tests are like the opening checklist: try every till and every door before customers arrive. This script reads the current tests and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/get-script-help.sh --name install-keycloak --examples`

### `run-unit-tests`

Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster.

Before a school play the teacher checks the costumes, the lights and the script - without an audience. Unit tests check the toolkit's own parts the same way: no cluster needed, nothing can break.

- **Kind of operation:** works on this computer only

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-operating-system` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-prerequisites` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-jq` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-curl` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-openssl` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-script-help` | The requested information on standard output. Progress and hints go to standard error. |
| `run-unit-tests` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/00-prerequisites/check-operating-system.sh` - Show the operating system, CPU architecture and shell, and say whether the combination is supported.
- `./scripts/00-prerequisites/check-prerequisites.sh` - Check the required tools, their versions and (optionally) access to the cluster.
- `./scripts/42-testing/run-unit-tests.sh` - Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Starting a script with `sh script.sh`. | Use `./script.sh` or `bash script.sh`: the scripts need Bash, not a plain `sh`. |
| Files with Windows line endings after a copy from Windows. | Unpack the archive on the target system, or let git handle it: `.gitattributes` keeps `.sh` files with Unix line endings. |
| Putting a password in an option. | Options are visible in the process list. Use the secret scripts, which read from a prompt or a protected file. |
| Running everything as root. | Not needed. Only your cluster permissions matter. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| "Permission denied" when starting a script. | `check-operating-system` |
| "command not found: kubectl". | `check-kubectl` |
| JSON output is not pretty. | `check-jq` |
| A proxy blocks downloads. | `check-internet-connectivity` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Scripts quote every argument and never evaluate input as shell code.
- Temporary files are private (mode 600) and removed when the script ends, also after Ctrl+C.
- Nothing is written outside the toolkit folder unless you name a path.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

The toolkit leaves nothing on your system outside its own folder and the paths you named.

## 18. Official links

- <https://www.gnu.org/software/bash/manual/bash.html>
- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>
- <https://www.shellcheck.net/wiki/Home>
- <https://bats-core.readthedocs.io/en/stable/>
- <https://pester.dev/docs/quick-start>
- <https://helm.sh/docs/helm/helm_lint/>
- <https://playwright.dev/docs/intro>

---

Next: [Windows Guide](06-Windows-Guide.md) - Back to the [list of guides](README.md).
