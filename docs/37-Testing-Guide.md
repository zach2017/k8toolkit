# Testing Guide

> How the toolkit tests itself and a platform installed with it - and how to read PASS, WARNING, FAIL and NOT RUN.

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

There are two kinds of tests. Tests of the **toolkit itself** need no cluster: syntax, linters, library tests with stand-in tools, chart tests. Tests of an **installed platform** talk to a cluster and check sign-in, roles, mTLS and scaling.

## 2. Why it matters

A script that was never run is a guess. And a test report that says "passed" for something that could not be tested is worse than no report. So every test has four possible results, and NOT RUN is never counted as passed.

## 3. How it works

Each `run-*-tests` script is a **suite**: a list of tests with one result line each. Results are written to `output/test-results/`, with the full output of every test in a log file.

For the tests without a cluster, `kubectl`, `helm`, `docker` and `az` are replaced by stand-ins (`tests/mocks/`) that record what a script asked for. That is how "a deletion without `--yes` deletes nothing" can be proven without a cluster.

## 4. Grocery store analogy

Tests are like the opening checklist: try every till and every door before customers arrive.

## 5. School analogy

Tests are like a fire drill: prove that the plan works before it is needed.

## 6. Architecture diagram

**Test suites**

```mermaid
flowchart LR
  ALL["run-all-tests"] --> U["run-unit-tests"]
  ALL --> H["run-helm-tests"]
  ALL --> X["run-cross-platform-tests"]
  ALL --> J["run-java-tests"]
  ALL --> I["run-integration-tests"]
  ALL --> SEC["run-security-tests"]
  ALL --> SSO["run-sso-tests"]
  ALL --> M["run-mtls-tests"]
  ALL --> K["run-keda-tests"]
  U -. "no cluster" .-> R["output/test-results"]
  H -. "no cluster" .-> R
  X -. "no cluster" .-> R
  J -. "needs JDK 25" .-> R
  I -. "needs a test cluster" .-> R
  SEC -. "needs a test cluster" .-> R
  SSO -. "needs a test cluster" .-> R
  M -. "needs a test cluster" .-> R
  K -. "needs a test cluster" .-> R
  R --> G["generate-test-report"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- For everything: Bash or PowerShell.
- Optional tools, each adding tests: ShellCheck, Bats, PowerShell 7, Pester, PSScriptAnalyzer, the helm-unittest plugin, kubeconform, a JDK 25, Node.js with Playwright.
- For the cluster suites: a **test** cluster with the demonstration installed.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Start without a cluster: `run-unit-tests`, `run-helm-tests`.
2. Compare the two shells: `run-cross-platform-tests` with `--category 07-pods` (all categories take several minutes).
3. Java: `run-java-tests`.
4. With a test cluster: `run-integration-tests`, `run-security-tests`, `run-sso-tests`, `run-mtls-tests`, `run-keda-tests`.
5. Everything: `run-all-tests`. Then `generate-test-report`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster | `./scripts/42-testing/run-unit-tests.sh` | `scripts\42-testing\run-unit-tests.bat` |
| Check every Helm chart of the toolkit - lint, rendering with default and example values, unit tests, schema validation - without a cluster | `./scripts/42-testing/run-helm-tests.sh` | `scripts\42-testing\run-helm-tests.bat` |
| Check that every script prints complete help without a cluster and that the Bash and PowerShell versions agree | `./scripts/42-testing/run-cross-platform-tests.sh --category 07-pods` | `scripts\42-testing\run-cross-platform-tests.bat --category 07-pods` |
| Run the tests of the Java applications - JUnit, Spring Security, mock JWT, role and certificate tests - with the Maven Wrapper | `./scripts/42-testing/run-java-tests.sh` | `scripts\42-testing\run-java-tests.bat` |
| Test an installed demonstration from the outside in - cluster, DNS, workloads, routing configuration, the applications - reading only | `./scripts/42-testing/run-integration-tests.sh --namespace demo` | `scripts\42-testing\run-integration-tests.bat --namespace demo` |
| Test the security of an installed demonstration - namespace hardening, policies, token checks at the mesh and at the API | `./scripts/42-testing/run-security-tests.sh --namespace demo` | `scripts\42-testing\run-security-tests.bat --namespace demo` |
| Test sign-in from end to end - discovery, issuer, keys, public page, protected page, login, single sign-on, logout, session end, API tokens, service accounts | `./scripts/42-testing/run-sso-tests.sh --namespace demo` | `scripts\42-testing\run-sso-tests.bat --namespace demo` |
| Test mutual TLS - in the mesh (sidecars) and in the Java applications (their own certificates) | `./scripts/42-testing/run-mtls-tests.sh --namespace demo` | `scripts\42-testing\run-mtls-tests.bat --namespace demo` |
| Test event-driven autoscaling - KEDA is installed, its metrics API answers, the scaler of a Deployment is ready and nothing competes with it | `./scripts/42-testing/run-keda-tests.sh --namespace demo` | `scripts\42-testing\run-keda-tests.bat --namespace demo` |
| Run the test suites in order - always the ones without a cluster, and with --with-cluster also the ones for an installed demonstration | `./scripts/42-testing/run-all-tests.sh --category 07-pods` | `scripts\42-testing\run-all-tests.bat --category 07-pods` |
| Print the recorded test results - one line per suite, or with --details one line per test | `./scripts/42-testing/generate-test-report.sh` | `scripts\42-testing\generate-test-report.bat` |
| Check that the Bash and the PowerShell version of every script print exactly the same help | `./scripts/42-testing/validate-script-parity.sh --category 07-pods` | `scripts\42-testing\validate-script-parity.bat --category 07-pods` |

## 11. Explanation of every command

### `run-unit-tests`

Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster.

Before a school play the teacher checks the costumes, the lights and the script - without an audience. Unit tests check the toolkit's own parts the same way: no cluster needed, nothing can break.

- **Kind of operation:** works on this computer only

### `run-helm-tests`

Check every Helm chart of the toolkit - lint, rendering with default and example values, unit tests, schema validation - without a cluster.

Tests are like the opening checklist: try every till and every door before customers arrive. This script runs a sequence of steps.

- **Kind of operation:** works on this computer only

### `run-cross-platform-tests`

Check that every script prints complete help without a cluster and that the Bash and PowerShell versions agree.

Tests are like the opening checklist: try every till and every door before customers arrive. This script runs a sequence of steps.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/run-cross-platform-tests.sh`

### `run-java-tests`

Run the tests of the Java applications - JUnit, Spring Security, mock JWT, role and certificate tests - with the Maven Wrapper.

Each classroom takes its own test. A class whose test cannot be held (no room, no paper) is written down as 'not held', not as 'passed'.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `test: test-java-project --name <name>`
  - `test: test-java-project --name java-home`
  - `test: test-java-project --name java-api-server`
  - `test: test-java-project --name java-web-client`
  - `test: test-java-project --name java-admin`
  - `test: test-java-project --name java-service-client`
  - ... and 2 more (see `--help`)
- **Another example:** `./scripts/42-testing/run-java-tests.sh --name java-api-server`

### `run-integration-tests`

Test an installed demonstration from the outside in - cluster, DNS, workloads, routing configuration, the applications - reading only.

Tests are like the opening checklist: try every till and every door before customers arrive. This script runs a sequence of steps.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `test: check-cluster-connectivity`
  - `test: check-cluster-permissions`
  - `test: check-core-dns`
  - `test: validate-helm-chart --namespace <ns> --release tk-validate --chart <root>/helm/java-application --values <root>/helm/java-application/ci/test-values.yaml`
  - `test: check-java-readiness --namespace <ns> --name java-home`
  - `test: check-java-readiness --namespace <ns> --name java-api-server`
  - ... and 5 more (see `--help`)
- **Another example:** `./scripts/42-testing/run-integration-tests.sh --profile kind --namespace demo`

### `run-security-tests`

Test the security of an installed demonstration - namespace hardening, policies, token checks at the mesh and at the API.

Tests are like the opening checklist: try every till and every door before customers arrive. This script runs a sequence of steps.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `test: check-namespace-security --namespace <ns>`
  - `test: check-pod-security-standards --namespace <ns>`
  - `test: check-network-isolation --namespace <ns>`
  - `test: check-public-services --namespace <ns>`
  - `test: check-authorization-policies --namespace <ns>`
  - `test: test-jwt-authentication --namespace <ns> --service <service> --path /api/profile`
  - ... and 3 more (see `--help`)

### `run-sso-tests`

Test sign-in from end to end - discovery, issuer, keys, public page, protected page, login, single sign-on, logout, session end, API tokens, service accounts.

Tests are like the opening checklist: try every till and every door before customers arrive. This script runs a sequence of steps.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `test: check-oidc-discovery`
  - `test: check-oidc-issuer --namespace <ns>`
  - `test: check-jwks --namespace <ns>`
  - `test: check-oidc-audience --namespace <ns>`
  - `test: test-public-home --namespace <ns>`
  - `test: test-protected-page --namespace <ns>`
  - ... and 7 more (see `--help`)

### `run-mtls-tests`

Test mutual TLS - in the mesh (sidecars) and in the Java applications (their own certificates).

Tests are like the opening checklist: try every till and every door before customers arrive. This script runs a sequence of steps.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `test: verify-mtls --namespace <ns>`
  - `test: test-mtls-success --namespace <ns> --service <service> --path /api/hello`
  - `test: test-mtls-rejection --namespace <ns> --service <service> --path /api/hello`
  - `test: test-java-mtls --namespace <ns>`

### `run-keda-tests`

Test event-driven autoscaling - KEDA is installed, its metrics API answers, the scaler of a Deployment is ready and nothing competes with it.

Tests are like the opening checklist: try every till and every door before customers arrive. This script runs a sequence of steps.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `test: check-keda-prerequisites`
  - `test: check-keda-metrics`
  - `test: check-keda-scaler --namespace <ns> --name <deployment>`
  - `test: check-scaling-target --namespace <ns> --deployment <deployment>`
- **Another example:** `./scripts/42-testing/run-keda-tests.sh --namespace demo --deployment queue-worker`

### `run-all-tests`

Run the test suites in order - always the ones without a cluster, and with --with-cluster also the ones for an installed demonstration.

The end-of-year exams: every subject has its own paper, and the report card lists each subject with its mark. A subject whose exam could not be held shows 'not held' - it is not quietly given a pass.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `test: run-unit-tests`
  - `test: run-helm-tests`
  - `test: run-cross-platform-tests [--category=<category>]`
  - `test: run-java-tests`
  - `test: run-integration-tests --namespace <ns>`
  - `test: run-security-tests --namespace <ns>`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/42-testing/run-all-tests.sh --with-java`

### `generate-test-report`

Print the recorded test results - one line per suite, or with --details one line per test.

Tests are like the opening checklist: try every till and every door before customers arrive. This script collects information about the tests and writes a report you can save or share.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/generate-test-report.sh --details`

### `validate-script-parity`

Check that the Bash and the PowerShell version of every script print exactly the same help.

Tests are like the opening checklist: try every till and every door before customers arrive. This script checks the tests against the rules before anything is applied.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/validate-script-parity.sh`

## 12. Expected output

| Script | What you should see |
|---|---|
| `run-unit-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `run-helm-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `run-cross-platform-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `run-java-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `run-integration-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `run-security-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `run-sso-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `run-mtls-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `run-keda-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `run-all-tests` | The requested information on standard output. Progress and hints go to standard error. |
| `generate-test-report` | The requested information on standard output. Progress and hints go to standard error. |
| `validate-script-parity` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/42-testing/run-unit-tests.sh` - Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster.
- `./scripts/42-testing/run-helm-tests.sh` - Check every Helm chart of the toolkit - lint, rendering with default and example values, unit tests, schema validation - without a cluster.
- `./scripts/42-testing/validate-script-index.sh` - Check the catalog - every script exists as .sh, .ps1 and .bat, nothing is missing from the catalog, and the files match the registry.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Reading NOT RUN as passed. | It means "could not be tested here". The suite ends with exit code 19, not 0. |
| Running the cluster suites against production. | Use Kind, Docker Desktop or a dedicated test cluster. |
| Testing only the happy case. | The security suites test what must be refused: no token, forged token, wrong role, no certificate. |
| Trusting a result from another computer. | `generate-test-report` shows what ran on **this** computer. `TEST-RESULTS.md` says what was tested before delivery. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A suite reports FAIL. | `generate-test-report` |
| Many tests are NOT RUN. | `check-prerequisites` |
| Bash and PowerShell differ. | `validate-script-parity` |
| A cluster test fails. | `verify-complete-demo` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Tests with stand-ins never contact a cluster, a registry or a cloud account.
- Sign-in tests read passwords from the demonstration Secret; passwords and tokens are never printed or logged.
- Load is never generated by a test suite.
- CI pipelines need no production access; see `ci/`.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Test results are files in `output/test-results/`. Delete the folder to start fresh.

## 18. Official links

- <https://github.com/helm-unittest/helm-unittest>
- <https://www.shellcheck.net/wiki/Home>
- <https://bats-core.readthedocs.io/en/stable/>
- <https://pester.dev/docs/quick-start>
- <https://helm.sh/docs/helm/helm_lint/>
- <https://playwright.dev/docs/intro>

---

Next: [Cleanup Guide](38-Cleanup-Guide.md) - Back to the [list of guides](README.md).
