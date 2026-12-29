# Kubernetes Platform Toolkit

A toolkit of **1042 small scripts** for Kubernetes, Istio, KEDA, Keycloak,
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
| understand a topic | [docs/README.md](docs/README.md) - 46 guides in plain language |
| learn by doing | [examples/README.md](examples/README.md) - 23 worked examples |
| learn the commands behind the scripts, typed by hand | [learn/tutorial.html](learn/tutorial.html) (or [learn/TUTORIAL.md](learn/TUTORIAL.md)) - one worked example, then 22 chapters with `kubectl`, `helm`, `az`, Docker and Podman |
| test myself | [learn/quiz.html](learn/quiz.html) - 115 troubleshooting questions with hints; 75% right gives a certificate to print or download |
| know what was tested | [TEST-RESULTS.md](TEST-RESULTS.md) and [IMPLEMENTATION-STATUS.md](IMPLEMENTATION-STATUS.md) |
| know which versions are used | [VERSION-MATRIX.md](VERSION-MATRIX.md) (the platform) and [IMAGES.md](IMAGES.md) (every image, also of your services) |
| bring a service to a new image version without downtime | [docs/46-Image-List-and-Upgrades.md](docs/46-Image-List-and-Upgrades.md) |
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
| `scripts/` | 50 categories (`00-prerequisites` to `49-image-upgrades`), 1042 tasks, each as `.sh`, `.ps1` and `.bat`, with a README per category |
| `lib/` | The shared libraries the scripts use: `bash/`, `powershell/`, `common/` |
| `config/` | Profiles (`kind`, `docker-desktop`, `aks`, `generic`, `onprem`, `airgap`), pinned versions (`versions.yaml`), the image list of your services (`images.yaml`), Helm values |
| `helm/` | Nine charts: `java-application`, `keycloak`, `keycloak-realm`, `postgresql`, `istio-gateway-config`, `istio-routing`, `istio-security`, `keda-scaling`, `monitoring` |
| `applications/` | Seven Java 25 Spring Boot applications: public home page, web client with login, protected API, service client, administration, and an mTLS server and client |
| `examples/` | 23 examples, five steps each (check, setup, verify, test, cleanup) |
| `docs/` | 46 guides, the Prometheus query guide, and all diagrams |
| `learn/` | The tutorial "Kubernetes by hand" (Markdown and one HTML page) and the quiz (one HTML page), both built from `learn/content` |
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

## One image list, and upgrades without downtime

`config/images.yaml` is the one list of the image versions your services run
([IMAGES.md](IMAGES.md) is a copy for reading). Three scripts answer the
everyday questions:

```bash
./scripts/49-image-upgrades/list-images.sh             # what the list says
./scripts/49-image-upgrades/get-running-images.sh      # what the pods really run, in every namespace
./scripts/49-image-upgrades/compare-images.sh          # do list and cluster agree?
```

One script brings a service to a new version. It starts the new version
**next to** the running one, tests it before any user reaches it, lets Istio
move the requests over in steps (10, 50, 100 percent), and only then makes it
permanent. The old version keeps running until the new one has proven itself:

```bash
./scripts/49-image-upgrades/upgrade-image.sh --name java-api-server --tag 1.0.1 --dry-run
./scripts/49-image-upgrades/upgrade-image.sh --name java-api-server --tag 1.0.1
./scripts/49-image-upgrades/get-image-upgrade-status.sh --name java-api-server
./scripts/49-image-upgrades/rollback-image-upgrade.sh --name java-api-server     # back, at any time
```

If a test fails or the new version turns unhealthy, every request goes back to
the old version by itself. Requests are never sent back to a version that has
no Ready pod (an autoscaler may have shrunk it): the script stops and says
what to do. Each step is also a script of its own
(`start-image-upgrade`, `test-image-candidate`, `shift-image-traffic`,
`promote-image-upgrade`). How it works, with pictures:
[docs/46-Image-List-and-Upgrades.md](docs/46-Image-List-and-Upgrades.md).
The route switch was tested against the Kubernetes API of a simulated cluster,
not with a real Istio mesh - run `run-image-upgrade-tests` on a test cluster
before you rely on it.

## Learn the commands, then take the quiz

A script saves typing - and hides what is typed. The folder [learn/](learn/README.md)
is the other half of the toolkit: the **raw commands**, and how to find and
fix what breaks by hand.

- **[The tutorial](learn/tutorial.html)** ([Markdown](learn/TUTORIAL.md)) starts
  with one example you type from start to finish - build an image, run it in a
  kind cluster, break it, fix it, upgrade it - with every step for Docker and
  for Podman. Then come 22 short chapters: background, commands, options with
  their good and bad sides, good habits, and 115 "fix-it cards".
- **[The quiz](learn/quiz.html)** asks those 115 cards as questions. The hint
  shows the commands to look with - `kubectl`, `helm`, `az`, `docker` or
  `podman`, never a toolkit script - and, asked a second time, the steps that
  fix the problem. Your score stays in your browser. With 75% right in an exam
  you get a certificate to print or to download as a picture.

Both are single files that open with a double click and load nothing from the
network. What was checked and what was not is said in
[TEST-RESULTS.md](TEST-RESULTS.md): the `kubectl`, `helm` and `docker` lines
were compared with the help of those tools, but the `docker`, `podman`,
`kind`, `az` and `istioctl` commands of the tutorial were not run.

## Safety, in five lines

- Scripts never install software or change your computer by themselves.
- Secret values are never printed and never belong on a command line.
- Changes can be previewed with `--dry-run`; deletions need `--yes`.
- System namespaces and the contexts you list as protected are never touched by destructive scripts.
- Versions are pinned (`config/versions.yaml`, `config/images.yaml`); the tag `latest` is not used.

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

- **Run:** every Bash and PowerShell script parses; help of all scripts is identical in both shells; 54 Bash and 52 PowerShell behaviour tests pass against stand-in tools; all charts lint, render and pass their unit tests; many scripts ran against a real Kubernetes API server without nodes - among them a complete image upgrade and rollback, in both shells.
- **Not run:** anything on Windows (`.bat`, Windows PowerShell 5.1), macOS, a live Istio, Keycloak, KEDA or Prometheus, Azure AKS, the Java build and its tests, the browser tests, the CI pipelines. For the image upgrade this means: the route objects really changed, but no Istio proxy carried requests.

Run `scripts/42-testing/run-all-tests` on your own system to see what holds there.

## Licence

MIT - see [LICENSE](LICENSE). The licence was chosen as a default; replace it
if your organisation needs another one.
