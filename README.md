# Kubernetes Platform Toolkit

A toolkit of **1028 small scripts** for Kubernetes, Istio, KEDA, Keycloak,
mutual TLS and Java 25 Spring Boot - one script per task, for Linux and macOS
(`.sh`) and for Windows (`.bat` with PowerShell, no WSL or Git Bash needed).

**The idea: one script, one job.** `get-pods` lists pods. `install-keycloak`
installs Keycloak. `test-sso-login` proves that single sign-on works. Every
script explains itself (`--help`), can preview a change (`--dry-run`), asks
before it deletes (`--yes`) and ends with a meaningful exit code.

Think of a grocery store: the cluster is the store, and this toolkit is the
drawer of tools behind the customer service desk - a price gun, a key for the
till, a thermometer for the freezer. Each tool does one thing, has a label, and
goes back into the drawer.

## Start here

| I want to ... | Read |
|---|---|
| try it in ten minutes on my laptop | [QUICKSTART.md](QUICKSTART.md) |
| install the tools and set up a profile | [INSTALLATION.md](INSTALLATION.md) |
| find a script | [SCRIPT-INDEX.html](SCRIPT-INDEX.html) (searchable, works offline) or [SCRIPT-INDEX.md](SCRIPT-INDEX.md) |
| understand a topic | [docs/README.md](docs/README.md) - 45 guides in plain language |
| learn by doing | [examples/README.md](examples/README.md) - 22 worked examples |
| know what was tested | [TEST-RESULTS.md](TEST-RESULTS.md) and [IMPLEMENTATION-STATUS.md](IMPLEMENTATION-STATUS.md) |
| know which versions are used | [VERSION-MATRIX.md](VERSION-MATRIX.md) |
| know the safety rules | [SECURITY.md](SECURITY.md) |

## A first look

```bash
# Linux and macOS
./scripts/00-prerequisites/check-prerequisites.sh
./scripts/07-pods/get-pods.sh --namespace demo
./scripts/07-pods/get-pods.sh --help
```

```bat
rem Windows (Command Prompt or PowerShell)
scripts\00-prerequisites\check-prerequisites.bat
scripts\07-pods\get-pods.bat --namespace demo
scripts\07-pods\get-pods.bat /?
```

The options are the same on every platform: `--namespace`, `--context`,
`--profile`, `--output json`, `--dry-run`, `--yes`, `--timeout`, `--help`.

## What is inside

| Folder | Content |
|---|---|
| `scripts/` | 49 categories (`00-prerequisites` to `48-optional-components`), 1028 tasks, each as `.sh`, `.ps1` and `.bat`, with a README per category |
| `lib/` | The shared libraries the scripts use: `bash/`, `powershell/`, `common/` |
| `config/` | Profiles (`kind`, `docker-desktop`, `aks`, `generic`, `onprem`, `airgap`), pinned versions, Helm values |
| `helm/` | Nine charts: `java-application`, `keycloak`, `keycloak-realm`, `postgresql`, `istio-gateway-config`, `istio-routing`, `istio-security`, `keda-scaling`, `monitoring` |
| `applications/` | Seven Java 25 Spring Boot applications: public home page, web client with login, protected API, service client, administration, and an mTLS server and client |
| `examples/` | 22 examples, five steps each (check, setup, verify, test, cleanup) |
| `docs/` | 45 guides, the Prometheus query guide, and all diagrams |
| `manifests/` | Ready-made RBAC roles, a Kind cluster file, optional components |
| `tests/` | Bats and PowerShell tests with stand-ins for kubectl, helm, docker and az; parity tests; browser tests |
| `ci/` | Pipelines for GitHub Actions, Azure DevOps and Jenkins |
| `registry/`, `tools/` | The description every script is generated from, and the generators |
| `backups/`, `certificates/`, `output/`, `reports/` | Empty folders the scripts write into (ignored by git) |

## The platform the toolkit can build

```mermaid
flowchart TB
  B["Browser"] -->|"HTTPS"| GW["Istio ingress gateway"]
  GW --> HOME["java-home (public)"]
  GW --> WEB["java-web-client (login)"]
  GW --> ADMIN["java-admin (admin role)"]
  GW --> API["java-api-server (tokens)"]
  GW --> KC["Keycloak"]
  WEB -->|"Bearer token"| API
  SVC["java-service-client"] -->|"client credentials"| API
  KC --> PG[("PostgreSQL")]
  MC["java-mtls-client"] ==>|"mutual TLS"| MS["java-mtls-server"]
  KEDA["KEDA"] -. "scales" .-> API
  PROM["Prometheus and Grafana"] -. "scrapes" .-> API
```

One command builds it step by step (preview first):

```bash
./scripts/46-demos/run-complete-demo.sh --profile kind --namespace demo --dry-run
./scripts/46-demos/run-complete-demo.sh --profile kind --namespace demo --with-mtls --with-keda --with-monitoring
./scripts/46-demos/verify-complete-demo.sh --namespace demo
```

If step 23 of 36 fails, fix the cause and continue with `--resume` - not from
the beginning.

## Safety, in five lines

- Scripts never install software or change your computer by themselves.
- Secret values are never printed and never belong on a command line.
- Changes can be previewed with `--dry-run`; deletions need `--yes`.
- System namespaces and the contexts you list as protected are never touched by destructive scripts.
- Versions are pinned (`config/versions.yaml`); the tag `latest` is not used.

More in [SECURITY.md](SECURITY.md).

## How the scripts are made

Every task is described once, in `registry/NN-category.yaml`. From that one
description `tools/generate.py` writes the Bash script, the PowerShell script,
the batch wrapper, the help text and the catalog. That is why the three forms
of a script cannot drift apart. To change a script, change the registry and
run `scripts/42-testing/generate-script-index.sh` (see `tools/README.md`).

## What has been tested - honestly

The toolkit was built and tested in a sandbox **without** Docker, a real
cluster with nodes, Windows, macOS or Azure. What ran there, what ran only
against stand-ins, and what could not be run at all is written down per item
in [TEST-RESULTS.md](TEST-RESULTS.md). In short:

- **Run:** every Bash and PowerShell script parses; help of all scripts is identical in both shells; 31 Bash and 29 PowerShell behaviour tests pass against stand-in tools; all charts lint, render and pass their unit tests; many scripts ran against a real Kubernetes API server without nodes.
- **Not run:** anything on Windows (`.bat`, Windows PowerShell 5.1), macOS, a live Istio, Keycloak, KEDA or Prometheus, Azure AKS, the Java build and its tests, the browser tests, the CI pipelines.

Run `scripts/42-testing/run-all-tests` on your own system to see what holds there.

## Licence

MIT - see [LICENSE](LICENSE). The licence was chosen as a default; replace it
if your organisation needs another one.
# k8toolkit
