# Implementation Status

What exists, how far it was verified, what was decided along the way and what remains.
The numbers behind every "tested" in this file are in [TEST-RESULTS.md](TEST-RESULTS.md).

## 1. Where the project stands

**Everything in the specification is written. Not everything could be tested.**

| Part | Delivered |
|---|---|
| Task scripts | 1042 tasks in 50 categories (`scripts/00-prerequisites` to `scripts/49-image-upgrades`), each as `.sh`, `.ps1` and `.bat` = 3126 files, plus a README per category |
| Shared libraries | `lib/bash` (15 files), `lib/powershell` (14 files), `lib/common` (script map, error catalog, tool list, sign-in helper, output helpers) |
| Configuration | `config/defaults.env`, six profile templates (docker-desktop, kind, aks, generic, onprem, airgap), `versions.yaml`, `images.yaml` (the image list of the services), `repositories.yaml`, `namespaces.yaml`, value files for the charts of other projects |
| Script registry and generator | `registry/*.yaml` (one description per task), `tools/generate.py` |
| Java 25 applications | 7 Spring Boot projects in `applications/` with Maven wrappers, Dockerfiles and unit tests |
| Helm charts | 9 charts in `helm/` with value files per environment, schemas and chart unit tests |
| Manifests | `manifests/` (Kind cluster, RBAC roles, Kafka) |
| Demonstrations | 8 `run-...-demo` scripts, `verify-complete-demo`, `cleanup-complete-demo` (`scripts/46-demos`) |
| Examples | 23 folders in `examples/`, each with five steps for Linux/macOS and Windows |
| Tests | `tests/` (Bats, PowerShell tests, stand-in tools, two-shell comparison, simulated cluster, Playwright browser tests), 19 scripts in `scripts/42-testing` |
| CI | `ci/` for GitHub Actions, Azure DevOps and Jenkins |
| Documentation | 46 guides and the Prometheus guide in `docs/`, 32 diagrams, offline HTML in `docs/html`, two Word guides and one PDF guide |
| Script catalog | `SCRIPT-INDEX.md`, `.html` (searchable, works offline), `.json`, `.csv` |
| Tutorial and quiz | `learn/TUTORIAL.md` and `learn/tutorial.html` (the raw commands: one worked example, 22 chapters, Docker and Podman), `learn/quiz.html` (115 questions, hints, score in local storage, certificate from 75%); built from `learn/content` by `tools/build-learn.py` (section 3b) |
| Reports | `TEST-RESULTS.md`, `VERSION-MATRIX.md`, `IMAGES.md` (the image list as a page), this file |

Of the script names the specification lists, every one exists (870 names). 158 more scripts are tasks the specification describes in words, plus helpers the demonstrations need. 14 scripts were added afterwards on request: the image list and the image upgrade (section 3a).

**By the specification's own definition of done the project is not done yet.** Two items could not be shown at all (the Java applications compile; images run on Kind), and several are implemented but were never run against the real component. Section 4 lists each item. Section 6 lists what remains.

## 2. Progress by phase

"Tested" below means: in the test environment described in TEST-RESULTS.md, section 3 - a simulated cluster and stand-ins, on Linux only.

| Phase | Deliverable | Written | Tested |
|---:|---|---|---|
| 1 | Repository structure, shared libraries, help system | Done | Help identical in Bash and PowerShell for all scripts; library behaviour covered by Bats and PowerShell tests |
| 2 | Prerequisite checks and configuration | Done (categories 00, 01) | Ran in both shells; profile precedence and masking tested |
| 3 | Cluster, context, namespace and node utilities | Done (02 to 05) | Ran against the simulated cluster |
| 4 | Deployments, pods, services and logs | Done (06 to 10) | Ran against the simulated cluster; logs are sample lines there |
| 5 | Networking, storage, configuration and RBAC | Done (11 to 15) | Ran against the simulated cluster; in-pod checks answered by a stand-in |
| 6 | Helm, Docker and Kind utilities | Done (16 to 18) | Helm: ran. Docker and Kind: not tested (no engine, no Kind) |
| 7 | Azure AKS utilities | Done (19) | Not tested (no Azure CLI, no subscription) |
| 8 | Istio installation and routing | Done (20, 21; charts `istio-gateway-config`, `istio-routing`) | Charts render and pass unit tests. With a real mesh: not tested |
| 9 | Istio security and mTLS | Done (22, 23; chart `istio-security`) | Certificate scripts ran. Mesh policies: not tested |
| 10 | PostgreSQL and Keycloak | Done (24, 28; charts `postgresql`, `keycloak`) | Charts installed on the simulated cluster. Real database and real Keycloak: not tested |
| 11 | Keycloak realm and SSO configuration | Done (25 to 27, 31; chart `keycloak-realm`) | Ran against stand-ins. Real Keycloak: not tested |
| 12 | Java 25 Spring Boot applications | Done (7 projects) | **Not compiled, not tested** (no JDK 25, Maven Central not reachable) |
| 13 | Java build and deployment | Done (29, 30; chart `java-application`) | Deploy scripts installed all seven releases on the simulated cluster. Builds: not tested |
| 14 | End-to-end authentication and authorization | Done (31, 46) | Sign-in flow against a stand-in. In a browser, through a gateway: not tested |
| 15 | KEDA and autoscaling | Done (32, 33; chart `keda-scaling`; queue demonstration) | Demonstration set up on the simulated cluster with a helper playing KEDA. Real scaling: not tested |
| 16 | Prometheus, Grafana, Kiali and tracing | Done (34 to 37; chart `monitoring`) | Query scripts against a stand-in; queries syntax-checked. Real components: not tested |
| 17 | Certificates, backup and restore | Done (38 to 40) | Ran (OpenSSL, backup and restore on the simulated cluster). cert-manager: not tested |
| 18 | Troubleshooting and reporting | Done (09, 43, 44) | Ran against the simulated cluster |
| 19 | Air-gapped deployment support | Done (47, profile `airgap`) | Lists, bundle and checksum validation ran. Mirroring: previews only |
| 20 | Optional components | Done (48) | Previews only; the queue demonstration's RabbitMQ manifest was applied on the simulated cluster |
| 21 | Automated testing and CI | Done (42, `tests/`, `ci/`) | Suites ran. CI pipelines never ran on a CI system |
| 22 | Documentation and packaging | Done | Built with validation; links checked; Word and PDF rendered and inspected |

## 3. Requirements by section of the specification

| Specification | Where it is |
|---|---|
| One script per task; Linux/macOS and Windows; consistent arguments | `scripts/`; every task has `.sh`, `.ps1`, `.bat`. Windows needs only what Windows ships: `cmd` and PowerShell. No WSL, no Git Bash |
| Profiles and precedence (command line, environment, profile, defaults) | `config/`, `lib/*/tk-config`, `scripts/01-configuration`, guide 04 |
| Help system (`--help`, `-h`, `/?`, `--examples`, `--explain`, `--version`) without cluster or tools | `lib/*/tk-help`; text generated from the registry |
| Exit codes 0 to 20 | `lib/bash/tk-core.sh`, `lib/powershell/Tk.Core.ps1`; listed in the help of every script and in guide 10 |
| Safety: confirmation, dry run or clearly marked preview, protected namespaces, bounded waits, masked secrets | Libraries; `SECURITY.md`; guides 32 and 38 |
| Prerequisites to RBAC (sections 7 to 19) | `scripts/00` to `scripts/15` |
| Helm, Docker, Kind, AKS | `scripts/16` to `scripts/19` |
| Istio, routing, security, mutual TLS | `scripts/20` to `scripts/23`, three charts |
| Keycloak, realms, clients, users, PostgreSQL | `scripts/24` to `scripts/28`, three charts |
| Java applications, build, deployment | `applications/`, `scripts/29`, `scripts/30`, chart `java-application` |
| Single sign-on (both ways: in the application, and at the gateway with OAuth2 Proxy) | `scripts/31`, guides 21 and 22 |
| KEDA, autoscaling, load tests (off by default, limited) | `scripts/32`, `scripts/33`, chart `keda-scaling` |
| Prometheus, Grafana, Kiali, tracing | `scripts/34` to `scripts/37`, chart `monitoring`, `docs/prometheus/` |
| Certificates, backup, restore, security checks | `scripts/38` to `scripts/41` |
| Tests, troubleshooting, reports, cleanup | `scripts/42` to `scripts/45` |
| Demonstrations and the examples (22 from the specification, 1 added) | `scripts/46`, `examples/` |
| Air-gapped installation, optional components | `scripts/47`, `scripts/48` |
| Documentation: 45 guides with 18 parts each, two analogies, diagrams (a 46th was added) | `docs/`, built by `tools/build-docs.py` |
| Script catalog and its scripts | `SCRIPT-INDEX.*`, `scripts/42-testing` |
| CI with 15 stages | `ci/` |
| Version verification | `config/versions.yaml`, `VERSION-MATRIX.md`, guide 41 |

## 3a. Added after the first delivery: image list and image upgrades

Requested afterwards: one list of the images in use, a simple process to upgrade an image and test it, a route switch from the old version to the new one with Istio, high availability, and a simple way back.

| Request | Where it is | Status |
|---|---|---|
| A global list of the current images of all services and pods | `config/images.yaml` (one entry per service), `IMAGES.md` (a copy for reading), `list-images`; `get-running-images` reads what the pods of every namespace really run; `compare-images` lays list and cluster side by side | UNIT TESTED: both shells, against the simulated cluster and with stand-ins |
| A simple process to upgrade an image | `upgrade-image --name SERVICE --tag VERSION`: one command. The steps are scripts of their own: `start-image-upgrade`, `test-image-candidate`, `shift-image-traffic` (or `set-image-traffic`), `promote-image-upgrade`, with `get-image-upgrade-status` and `check-image-upgrade-prerequisites` | UNIT TESTED - the whole flow ran on the simulated cluster in both shells: the suite `run-image-upgrade-tests` passed 11 of 11. Not INTEGRATION TESTED: that word is kept for runs against a real mesh |
| Test the new version | `test-image-candidate`: pods Ready, no restarts, health request, smoke request compared with the version in use - before any request of a user reaches the new version. While requests are moved, the new version is looked at after every step | Pod checks: tested against the real API of the simulated cluster. Health and smoke request: answered by a stand-in there (no container runs). A failing smoke test and pods that turn unhealthy were both provoked; the upgrade went back by itself in both shells |
| Istio moves the requests from the old version to the new one | Weights in VirtualServices, on every plain route to the service (gateway routes and routes inside the mesh; a route for callers inside the mesh is written when none exists). Steps such as 10, 50, 100 (canary) or 100 (blue-green) | The VirtualService objects really change, and the API server checked them against the real Istio resource definitions. **The effect on live traffic is NOT TESTED: no Istio proxy ran.** |
| High availability | The version in use keeps all its pods until the new one has taken over; each lane has at least two pods, spread over nodes, with a PodDisruptionBudget; pods are replaced "new first, old after"; the main release is upgraded while it gets no requests | Pod spreading, budgets and Service selection: observed on the simulated cluster (real scheduler and controllers, simulated nodes). Under real load: NOT TESTED |
| Simple rollback | `rollback-image-upgrade --name SERVICE`: while the old version still runs, every route goes back at once and the new lane is removed; after a finished upgrade the previous version is rolled out again with the same process. `upgrade-image --hold` keeps the fast way back open | UNIT TESTED on the simulated cluster, both shells, also across shells (started in one, rolled back in the other), also for routes left behind by a lane that was removed by hand |
| Going back must not make things worse | Before requests go back to the main lane the scripts count its Ready pods. With none (an autoscaler or somebody scaled it to zero) while the new lane still answers, they stop with exit code 15 and change nothing; `--force` goes on. `check-image-upgrade-prerequisites` warns when an autoscaler scales the service and names `pause-scaled-object` and `resume-scaled-object` | UNIT TESTED: provoked on the simulated cluster in both shells (the pods were scaled by hand), and in the unit tests of both shells. With a real autoscaler or KEDA: NOT TESTED |
| Services whose requests Istio cannot split | `strategy: rolling` in the list: Kubernetes replaces the pods one by one; Helm undoes the change when the new pods do not become Ready | Upgrade and rollback ran on the simulated cluster in both shells. Helm's automatic undo was not provoked |
| Accounts with rights in one namespace only | The scripts fall back to the routes of that namespace and say so | Tested with a namespace-limited account and with a read-only account (exit code 5, nothing changed) |

Limits that are part of the design: only services installed with the chart `helm/java-application` get two lanes; only plain HTTP routes are changed (routes with subsets or several destinations are named in a warning and left alone); callers without an Istio proxy always reach the main lane; the new lane is not autoscaled during an upgrade; a tool that keeps VirtualServices equal to a repository (Argo CD, Flux) must be paused for these routes; database changes are not undone.

## 3b. Added after the first delivery: the tutorial and the quiz

Requested afterwards: an HTML quiz that keeps its score in local storage and gives a certificate (print, download) from 75% right, as a static page with Tailwind CSS and JavaScript; hints that show the kubectl or other command and the manual steps, not the script; and a tutorial with the raw commands (kubectl, Azure CLI, Helm, Docker) that holds what the quiz asks, with questions for all areas to troubleshoot and fix, and with Podman examples.

| Request | Where it is | Status |
|---|---|---|
| An HTML quiz | `learn/quiz.html`: one file, opens with a double click. A short exam (2 questions from each of the 22 areas = 44), a full exam (115) and practice by area | UNIT TESTED in a headless Chromium: 29 checks (`tests/learn/browser-test.js`). Firefox, Safari and real phones: NOT TESTED |
| The score is kept in local storage | Key `k8s-toolkit-quiz-v1`: report card per area, best exam, an unfinished round, the name, the Docker/Podman choice. "Wipe my score" removes it after asking. A browser that gives no storage: the page says so and the quiz works until it is closed | Tested: reload in the middle of a round and after it; wipe; storage refused |
| 75% right gives a certificate | Rule: right answers x 100 >= 75 x questions, in an exam (33 of 44, 87 of 115). Practice never gives one. The certificate says that it is a self-study certificate | Tested at the line: 32 of 44 gives none, 33 of 44 gives one; 100% in practice gives none |
| Print and download | Print: the browser's print dialog, one landscape page ("Save as PDF" there gives a PDF). Download: a PNG picture of 2200 x 1556 pixels, drawn in the page | Tested in Chromium: the print is one landscape page; the download is a PNG with the name in the file name. Other browsers and real printers: NOT TESTED |
| Tailwind CSS and JavaScript, a static page | Tailwind CSS 4.3.5, **compiled** and written into the page (about 21 KB); plain JavaScript without a library; no CDN, no web font, no request to any server - so the page also works in an air-gapped place | Tested: no network request while the pages are used; the build fails when a page refers to a file on the network |
| A hint that shows the command and the manual steps, not the script | "Show the hint": the commands to look with. Asked again: the steps that fix it. After an answer both are shown with the reason. 265 command blocks; `kubectl`, `helm`, `az`, `docker`, `podman`, `istioctl` and others | Tested: every question has commands to look and to fix; none names a toolkit script or a path under `scripts/` (checked by the build and by the test) |
| A tutorial with the raw commands | `learn/TUTORIAL.md` (Markdown) and `learn/tutorial.html` (the same, with a menu, Copy buttons and a Docker/Podman switch). Written at a middle-school reading level: average sentence under 10 words | Every `kubectl`, `helm` and `docker` line (629) was compared with the built-in help of kubectl 1.38.0, Helm 4.3.3 and the Docker client 29.10.2: sub-commands and flags exist. The 17 `kubectl` lines of the worked example were accepted by the simulated cluster. **No Docker engine ran, and the `podman`, `kind`, `az` and `istioctl` lines were neither run nor compared: NOT TESTED** |
| It starts with one example, then gives background and details | Part 1: 13 steps from an empty folder to a running, broken, repaired and upgraded app in a kind cluster. Part 2: 22 chapters with a picture, background, words to know, commands, options with pros and cons, good habits. Part 3: quick tables | The outputs described in the example are those of a kind cluster; they were not recorded from a run |
| The information needed to pass the quiz | Every question of the quiz is a "fix-it card" of the tutorial, built from the same file; the quiz links each answer to its card | Tested: a card exists in the tutorial for each of the 115 questions |
| Questions for all areas, to troubleshoot and fix | 22 areas, 5 or 6 questions each: access, namespaces and nodes, deployments, pods, services, storage, configuration, permissions, Helm, images, kind, AKS, Istio, mutual TLS, single sign-on, PostgreSQL and backup, autoscaling, monitoring, certificates, image upgrades, air gap and cleanup, method | The build refuses an area with fewer than four questions. The answers were written and reviewed by the author of the toolkit, not by a second person |
| Podman examples | Every step that uses `docker` has a Podman version (42 command blocks in the tutorial, 18 steps in the questions), plus what differs: full image names, `podman machine`, `kind` with Podman, `az acr login` with Podman, several images in one archive | The build refuses a `docker` step without a Podman version. The Podman commands were not run: NOT TESTED |

Limits: the right answer is no longer the longest option (it was in 101 of 115 questions before a review; now the build reports it), but a quiz with four options can still be passed by a patient guesser, and hints are free. The certificate proves practice, not skill. The Word and PDF guides do not mention the tutorial and the quiz.

## 4. Definition of done, item by item

| # | Item | Status | Note |
|---:|---|---|---|
| 1 | Every required utility has a working implementation | IMPLEMENTED; most UNIT TESTED | No stubs. "Working" is shown only as far as TEST-RESULTS.md says: not on a live cluster |
| 2 | Every Bash script has a Windows batch entry point | IMPLEMENTED | 1042 of 1042. Never run on Windows: NOT TESTED |
| 3 | Every script supports help | UNIT TESTED | Identical in both shells |
| 4 | Every script validates its arguments | UNIT TESTED | Generated parser; unknown options, missing values and wrong types are refused with exit code 2 |
| 5 | Every script returns meaningful exit codes | UNIT TESTED | With stand-in tools and against the simulated cluster |
| 6 | Every script has usage examples | STATICALLY VALIDATED | The generator refuses an example with an option the script does not accept |
| 7 | Every script has associated documentation | IMPLEMENTED | Help, category README, and a guide named in the help |
| 8 | Every script is in the catalog | UNIT TESTED | `validate-script-index` |
| 9 | Kubernetes operations support explicit context selection | UNIT TESTED | `--context` and `--kubeconfig` on every cluster script; the active context is changed only by the context scripts |
| 10 | AKS utilities use appropriate Azure CLI commands | IMPLEMENTED, NOT TESTED | Written from the Azure CLI documentation; never run against Azure. BLOCKED |
| 11 | Local Kind image deployment works | **NOT TESTED** | No Docker, no Kind. BLOCKED |
| 12 | Helm charts render successfully | UNIT TESTED (own charts), NOT TESTED (charts of other projects) | See TEST-RESULTS.md, sections 5.2 and 7 |
| 13 | Java applications compile successfully | **NOT TESTED** | No JDK 25; Maven Central not reachable. BLOCKED. Only the syntax of the 62 source files was checked (Java 21 compiler, no syntax error). Please run `run-java-tests` first |
| 14 | Docker build files are complete | IMPLEMENTED, NOT TESTED | Per application a multi-stage `Dockerfile` (compiles inside Docker) and a `Dockerfile.prebuilt` (uses a jar built on your computer); no image was built |
| 15 | Keycloak realm configuration is repeatable | UNIT TESTED with a stand-in | The realm chart ran twice in a row on the simulated cluster. Real Keycloak: NOT TESTED |
| 16 | Spring Boot authentication is implemented | IMPLEMENTED, NOT TESTED | OAuth2 login, resource server, client credentials. Not compiled |
| 17 | Backend role authorization is enforced | IMPLEMENTED, NOT TESTED | In the application code and its unit tests; neither was run |
| 18 | Istio mTLS has positive and negative tests | IMPLEMENTED, NOT TESTED | `test-mtls-success`, `test-mtls-rejection`, `run-mtls-tests`; no mesh to run them against |
| 19 | Java mTLS has positive and negative tests | IMPLEMENTED, NOT TESTED | `test-java-mtls`, `test-invalid-certificate`, `test-expired-certificate`; certificates and Secrets were created, no connection was made |
| 20 | KEDA includes a working event-driven demonstration | IMPLEMENTED, NOT TESTED with KEDA | `run-keda-demo`: RabbitMQ queue, worker, ScaledObject with 0 to 5 pods, polling 15 s, cooldown 60 s. Set up on the simulated cluster; no real scaling was observed |
| 21 | Monitoring queries are documented | STATICALLY VALIDATED | 41 queries for 33 topics; syntax checked, not run |
| 22 | Backup and restore procedures are documented | IMPLEMENTED | Guides 31 and 43 |
| 23 | Destructive operations have safeguards | UNIT TESTED | Confirmation, `--yes`, dry run or preview, protected system namespaces |
| 24 | Sensitive information is protected | UNIT TESTED | Values masked; passwords from prompts or files, never from the command line; the delivery contains no private key |
| 25 | Documentation explains the commands in simple language | IMPLEMENTED | Written for a middle-school reading level with two analogies per guide. Not measured with a readability tool |
| 26 | The ZIP archive contains the required files | STATICALLY VALIDATED | Checked against the list in the specification when the archive was built |
| 27 | File references and relative paths are validated | STATICALLY VALIDATED | `tools/check-references.py --strict`, `tools/check-links.py` |
| 28 | No required implementation is replaced with a placeholder | IMPLEMENTED | No empty templates. The profile files are templates on purpose: you fill in your own values |

## 5. Decisions made without asking

| Decision | Why | If you disagree |
|---|---|---|
| Scripts are generated from `registry/` | 1042 tasks times three files cannot be kept consistent by hand. The three forms of a script cannot drift apart | Change the registry and run `tools/generate.py`; never edit a generated script |
| Every task has a `.ps1`; the `.bat` file starts it | The specification asks for Windows without WSL or Git Bash. PowerShell is part of Windows | - |
| Own charts for PostgreSQL and Keycloak (official images) instead of charts from other projects | Small, readable, pinned, no dependency on a chart whose licence or images may change | Point `install-helm-chart` at the chart you prefer |
| Kubernetes 1.36 as the pinned version | It is the AKS default and lies inside the documented ranges of the pinned Istio, KEDA, cert-manager and Helm versions; see `VERSION-MATRIX.md` | Change `config/versions.yaml` and run `check-version-compatibility` |
| Single sign-on in two variants | "Istio RequestAuthentication alone is not a browser login": option A does the login in the Spring applications, option B at the gateway with OAuth2 Proxy | Use one of them; do not mix them for the same host |
| The KEDA demonstration takes messages through RabbitMQ's management interface | It needs no custom image and no extra code | A real consumer uses AMQP |
| Offline documentation is `docs/html/` | Plain HTML with local styles and images, no content from the internet | - |
| MIT licence | A default had to be chosen | Replace `LICENSE` |
| Extra folder `registry/`, extra root files `SCRIPT-INDEX.*` and the three reports | Needed by the generator and by the deliverables list | - |
| Tests never touch outside systems | The specification asks for mocked or isolated tests. The regression pass closes outside hosts on purpose | - |

## 6. What remains

Nothing in this list is unwritten code. Every item is a test that needs a system the project could not be built on.

- [ ] **Compile and test the Java applications** with a JDK 25: `./scripts/42-testing/run-java-tests.sh`. Expect to fix compile errors: this code has never been through a compiler.
- [ ] **Windows:** run `scripts\42-testing\run-unit-tests.bat` and `run-cross-platform-tests.bat` in `cmd` and in Windows PowerShell 5.1.
- [ ] **macOS:** run `./scripts/42-testing/run-unit-tests.sh` (Bash 3.2).
- [ ] **Kind:** `run-basic-demo`, then `run-complete-demo --profile kind`, `verify-complete-demo`, `cleanup-complete-demo`.
- [ ] **Charts of other projects:** install each on a test cluster and run its `verify-...` script; adjust `config/values/*.yaml` where a chart has changed.
- [ ] **AKS:** start with the read-only scripts in `scripts/19-azure-aks`; then `run-complete-demo --profile aks` on a test cluster.
- [ ] **Single sign-on in a browser:** `run-sso-demo`, `run-sso-tests`, then the Playwright tests in `tests/e2e`.
- [ ] **Image upgrade with a real mesh:** on a test cluster with Istio, `./scripts/42-testing/run-image-upgrade-tests.sh --namespace demo --tag 1.0.1` while a load generator calls the service; watch for failed requests. Here the routes changed, but no proxy carried traffic.
- [ ] **Image upgrade of an autoscaled service:** upgrade a service that a HorizontalPodAutoscaler or KEDA scales, with `--hold`, and watch what the autoscaler does to the main lane; try `pause-scaled-object` before and `resume-scaled-object` after. Here the number of pods was set by hand.
- [ ] **Mutual TLS, KEDA, monitoring on a real cluster:** `run-mtls-demo` and `run-mtls-tests`, `run-keda-demo` and `run-keda-tests`, `run-monitoring-demo`.
- [ ] **Linters that were not installed:** PSScriptAnalyzer, Pester 5, kubeconform.
- [ ] **The tutorial on real tools:** work through Part 1 of `learn/TUTORIAL.md` once with Docker and once with Podman on a computer with kind; then try the `az` and `istioctl` commands of the chapters on a test cluster. They were written from the documentation and never run here.
- [ ] **The quiz and the tutorial in other browsers:** open `learn/quiz.html` in Firefox and Safari and on a phone; finish a round, print the certificate and download it. Only Chromium was used.
- [ ] **A second pair of eyes for the 115 questions:** have somebody who runs clusters read the answers and explanations in `learn/content`.
- [ ] **CI:** run the three pipelines on their systems.
- [ ] **Licence:** confirm or replace MIT.

Expect defects when you do this. The last test round alone found a dozen (TEST-RESULTS.md, section 6), several of them in scripts whose two versions agreed with each other and were both wrong. Please treat every status in this file as a claim about the test environment, not about your cluster.

## 7. For whoever continues

- Read `tools/README.md` and `tools/PROGRESS.md` first.
- Change a script: edit `registry/NN-category.yaml`, run `python3 tools/generate.py`, then `python3 tools/check-references.py --strict`.
- Change a guide: edit `tools/docs_content*.py`, run `python3 tools/build-docs.py`.
- Change an example: edit `tools/build-examples.py` and run it.
- After a version in `config/images.yaml` changed: `python3 tools/build-images-doc.py`.
- Change the tutorial or a quiz question: edit `learn/content/*.yaml`, run `python3 tools/build-learn.py`, then `node tests/learn/browser-test.js`. `learn/README.md` explains the file format and the rules.
- After test runs: `python3 tools/build-script-status.py`, `python3 tools/generate.py`, `python3 tools/build-test-results.py`.
