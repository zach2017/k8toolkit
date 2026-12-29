# Windows Guide

> How to run the `.bat` scripts in Command Prompt or PowerShell - without WSL or Git Bash.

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

On Windows every task is a `.bat` file that starts a PowerShell script of the same name. You can use Command Prompt, Windows PowerShell 5.1 or PowerShell 7. No Linux layer is needed.

## 2. Why it matters

Many teams work on Windows laptops. A toolkit that only runs in a Linux shell leaves them out, or pushes them into workarounds. Here Windows is a first-class platform with the same options and the same exit codes.

## 3. How it works

`task.bat` finds `task.ps1` next to it, starts PowerShell with a process-only execution policy, passes every argument through unchanged, and returns the exit code of the script.

The PowerShell script loads the library in `lib\powershell` and calls `kubectl.exe`, `helm.exe` and the other tools. The option names are the same as on Linux: `--namespace demo`, not `-Namespace demo`.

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

- Windows 10, Windows 11 or Windows Server with Windows PowerShell 5.1 (built in) or PowerShell 7.
- `kubectl.exe`; `helm.exe` for platform tasks; Docker Desktop to build images.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Unpack the toolkit, for example to `C:\Tools\k8s platform toolkit` - spaces are fine.
2. Open Command Prompt or PowerShell in that folder.
3. Run `scripts\00-prerequisites\check-powershell.bat`, then `check-prerequisites.bat`.
4. Help for any script: `task.bat /?` or `task.bat --help`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Show the operating system, CPU architecture and shell, and say whether the combination is supported | `./scripts/00-prerequisites/check-operating-system.sh` | `scripts\00-prerequisites\check-operating-system.bat` |
| Check the PowerShell version available on this computer (needed for the Windows scripts) | `./scripts/00-prerequisites/check-powershell.sh` | `scripts\00-prerequisites\check-powershell.bat` |
| Check the required tools, their versions and (optionally) access to the cluster | `./scripts/00-prerequisites/check-prerequisites.sh` | `scripts\00-prerequisites\check-prerequisites.bat` |
| Show the help of any script without knowing its folder | `./scripts/42-testing/get-script-help.sh --name get-pods` | `scripts\42-testing\get-script-help.bat --name get-pods` |
| List the scripts of the toolkit with their purpose - all of them or one category | `./scripts/42-testing/list-scripts.sh --category pods` | `scripts\42-testing\list-scripts.bat --category pods` |
| Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster | `./scripts/42-testing/run-unit-tests.sh` | `scripts\42-testing\run-unit-tests.bat` |

## 11. Explanation of every command

### `check-operating-system`

Show the operating system, CPU architecture and shell, and say whether the combination is supported.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/check-operating-system.sh --output json`

### `check-powershell`

Check the PowerShell version available on this computer (needed for the Windows scripts).

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/check-powershell.sh --output json`

### `check-prerequisites`

Check the required tools, their versions and (optionally) access to the cluster.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl get --raw=/readyz`
- **Another example:** `./scripts/00-prerequisites/check-prerequisites.sh --output json`

### `get-script-help`

Show the help of any script without knowing its folder.

Tests are like the opening checklist: try every till and every door before customers arrive. This script reads the current tests and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/get-script-help.sh --name install-keycloak --examples`

### `list-scripts`

List the scripts of the toolkit with their purpose - all of them or one category.

The index at the back of a cookbook: every recipe with one line about what it makes, grouped by chapter.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/list-scripts.sh --category 24`

### `run-unit-tests`

Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster.

Before a school play the teacher checks the costumes, the lights and the script - without an audience. Unit tests check the toolkit's own parts the same way: no cluster needed, nothing can break.

- **Kind of operation:** works on this computer only

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-operating-system` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-powershell` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-prerequisites` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-script-help` | The requested information on standard output. Progress and hints go to standard error. |
| `list-scripts` | The requested information on standard output. Progress and hints go to standard error. |
| `run-unit-tests` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/00-prerequisites/check-powershell.sh` - Check the PowerShell version available on this computer (needed for the Windows scripts).
- `./scripts/00-prerequisites/check-prerequisites.sh` - Check the required tools, their versions and (optionally) access to the cluster.
- `./scripts/42-testing/run-unit-tests.sh` - Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Using PowerShell-style options (`-Namespace demo`). | Use the same options as on Linux: `--namespace demo`. |
| Double-clicking a `.bat` file. | Start it from a terminal, so that you can read the output and pass options. |
| Changing the system-wide execution policy. | Not needed and not wanted. The wrapper sets a policy for its own process only; your organisation can tighten it with TK_PS_EXECUTION_POLICY. |
| Paths with spaces without quotes. | Put quotes around values with spaces: `--output-file "C:\My Reports\pods.json"`. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| "running scripts is disabled on this system". | `check-powershell` |
| A tool is installed but not found. | `check-operating-system` |
| Strange characters in the output. | `check-powershell` |
| Docker Desktop does not answer. | `check-docker` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The wrapper changes the execution policy for one process, never for the user or the computer.
- If your organisation signs scripts, set TK_PS_EXECUTION_POLICY to `AllSigned` and sign the files; see `SECURITY.md`.
- Secrets are read from a prompt or a protected file, never from an option.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

The toolkit leaves nothing on your system outside its own folder and the paths you named.

## 18. Official links

- <https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_execution_policies>
- <https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows>
- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>
- <https://www.shellcheck.net/wiki/Home>
- <https://bats-core.readthedocs.io/en/stable/>
- <https://pester.dev/docs/quick-start>
- <https://helm.sh/docs/helm/helm_lint/>
- <https://playwright.dev/docs/intro>

---

Next: [Kind Guide](07-Kind-Guide.md) - Back to the [list of guides](README.md).
