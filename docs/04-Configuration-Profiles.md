# Configuration Profiles

> One file per environment holds your settings; the command line always wins over the file.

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

A profile is a small text file, `config/NAME.env`, with lines like `DEMO_NAMESPACE=demo`. There is an example for every kind of environment: `kind`, `docker-desktop`, `aks`, `generic`, `onprem` and `airgap`.

## 2. Why it matters

Without profiles you would type the same context, namespace and host names on every command - and one day type the wrong one. A profile makes "the test cluster" one word: `--profile kind`.

## 3. How it works

A script looks for each setting in four places, in this order: the command line, an environment variable, the profile file, the built-in default. The first place that has a value wins.

So a file can never override what you typed. Values that look like secrets are masked whenever settings are shown - and real secrets do not belong in a profile at all.

## 4. Grocery store analogy

A configuration profile is like the opening-day checklist for one particular store: which doors, which tills, which opening hours.

## 5. School analogy

A configuration profile is like the timetable for one particular class: which room, which teacher, which hours.

## 6. Architecture diagram

**Where a setting comes from**

```mermaid
flowchart TB
  A["1. Option on the command line"] --> W["Value that is used"]
  B["2. Environment variable"] --> W
  C["3. Profile file config/NAME.env"] --> W
  D["4. Built-in default config/defaults.env"] --> W
  A -. "wins over" .-> B
  B -. "wins over" .-> C
  C -. "wins over" .-> D
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- The toolkit folder. No cluster is needed to work with profiles.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. See which profiles exist: `list-config-profiles`.
2. Create yours from an example: `initialize-config` with `--name kind` (or another name).
3. Edit `config/kind.env` in a text editor.
4. Check the file: `validate-config`.
5. Make it the default for your shell: `select-config-profile`. Or name it on each command with `--profile`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `PLATFORM` | `generic` | Kind of cluster: kind, docker-desktop, aks, generic. |
| `KUBE_CONTEXT` | `(empty)` | Context to use. Empty means the current one. |
| `DEFAULT_NAMESPACE` | `(empty)` | Namespace used when a script needs one and none is given. |
| `DEMO_NAMESPACE` | `demo` | Namespace of the demonstration applications. |
| `OUTPUT_FORMAT` | `table` | Default output: table, text, json, yaml, csv, markdown or html. |
| `DEFAULT_TIMEOUT` | `300` | Seconds to wait for the cluster. |
| `PROTECTED_NAMESPACES` | `default,kube-system,kube-public,kube-node-lease,istio-system,aks-istio-system,gatekeeper-system,calico-system,tigera-operator` | Namespaces the toolkit refuses to delete or clean. |
| `PROTECTED_CONTEXTS` | `*prod*,*production*` | Contexts in which destructive scripts refuse to run. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| List the configuration profiles and show which one is active | `./scripts/01-configuration/list-config-profiles.sh` | `scripts\01-configuration\list-config-profiles.bat` |
| Create your own profile files (config/NAME.env) from the examples | `./scripts/01-configuration/initialize-config.sh` | `scripts\01-configuration\initialize-config.bat` |
| Remember a profile as the default for later commands on this computer | `./scripts/01-configuration/select-config-profile.sh --name kind` | `scripts\01-configuration\select-config-profile.bat --name kind` |
| Show every effective setting with its value and where the value came from | `./scripts/01-configuration/display-config.sh` | `scripts\01-configuration\display-config.bat` |
| Print the effective value of one configuration key | `./scripts/01-configuration/get-config-value.sh --key KEYCLOAK_NAMESPACE --profile kind` | `scripts\01-configuration\get-config-value.bat --key KEYCLOAK_NAMESPACE --profile kind` |
| Check the effective configuration for missing or invalid values | `./scripts/01-configuration/validate-config.sh` | `scripts\01-configuration\validate-config.bat` |

## 11. Explanation of every command

### `list-config-profiles`

List the configuration profiles and show which one is active.

A configuration profile is like the opening-day checklist for one particular store: which doors, which tills, which opening hours. This script lists the settings that exist right now.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/01-configuration/list-config-profiles.sh --output json`

### `initialize-config`

Create your own profile files (config/NAME.env) from the examples.

A configuration profile is like the opening-day checklist for one store. The toolkit ships example checklists; this script makes your own copies so you can fill in your store's details. Your copies are ignored by Git, so they are never committed by accident.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/01-configuration/initialize-config.sh --name aks`

### `select-config-profile`

Remember a profile as the default for later commands on this computer.

A configuration profile is like the opening-day checklist for one particular store: which doors, which tills, which opening hours. This script remembers your choice on this computer.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/01-configuration/select-config-profile.sh --name aks --dry-run`

### `display-config`

Show every effective setting with its value and where the value came from.

A configuration profile is like the opening-day checklist for one particular store: which doors, which tills, which opening hours. This script shows the settings currently in effect.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/01-configuration/display-config.sh --output json`

### `get-config-value`

Print the effective value of one configuration key.

A configuration profile is like the opening-day checklist for one particular store: which doors, which tills, which opening hours. This script reads the current settings and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only

### `validate-config`

Check the effective configuration for missing or invalid values.

A configuration profile is like the opening-day checklist for one particular store: which doors, which tills, which opening hours. This script checks the settings against the rules before anything is applied.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/01-configuration/validate-config.sh --output json`

## 12. Expected output

| Script | What you should see |
|---|---|
| `list-config-profiles` | The requested information on standard output. Progress and hints go to standard error. |
| `initialize-config` | The requested information on standard output. Progress and hints go to standard error. |
| `select-config-profile` | The requested information on standard output. Progress and hints go to standard error. |
| `display-config` | The requested information on standard output. Progress and hints go to standard error. |
| `get-config-value` | The requested information on standard output. Progress and hints go to standard error. |
| `validate-config` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/01-configuration/validate-config.sh` - Check the effective configuration for missing or invalid values.
- `./scripts/01-configuration/display-config.sh` - Show every effective setting with its value and where the value came from.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Putting a password into a profile. | Profiles hold names and addresses. Secrets go into Kubernetes Secrets, created by the `create-*-secret` scripts. |
| Expecting the profile to override `--namespace`. | It never does. What you type wins. |
| Committing `config/*.env` to a shared repository. | Only the `.example` files are meant to be shared; your own files are ignored by git. |
| One profile for test and production. | Use one profile per cluster, and list production contexts in PROTECTED_CONTEXTS. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A setting has an unexpected value. | `get-config-value` |
| A profile is reported as not found (exit code 14). | `list-config-profiles` |
| A script uses the wrong cluster. | `validate-context` |
| A value is rejected. | `validate-config` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Sensitive values are masked when displayed.
- Profile files are read as data, never run as code.
- PROTECTED_NAMESPACES and PROTECTED_CONTEXTS stop deletions in places you list there.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Delete your own `config/NAME.env` file to remove a profile. The examples stay.

## 18. Official links

- <https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/>

---

Next: [Linux and macOS Guide](05-Linux-and-macOS-Guide.md) - Back to the [list of guides](README.md).
