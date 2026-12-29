# Changelog

All notable changes to this toolkit are written here, newest first.

## Unreleased - 2026-12-29

Added after the first release. The scripts still report version 1.0.0.

### Added

- **A global image list.** `config/images.yaml` holds, for every service, the
  image, the version in use, the version before and how a new version is
  rolled out. `list-images` shows it together with the versions the platform
  is pinned to (`config/versions.yaml`), `get-running-images` shows what the
  pods in every namespace really run, `compare-images` lays both side by
  side (exit code 20 when something differs), `set-image-version` corrects an
  entry. `IMAGES.md` is a copy for reading (`tools/build-images-doc.py`).
- **Image upgrades without downtime** (`scripts/49-image-upgrades`, 13
  scripts). `upgrade-image` starts the new version next to the running one as
  a second lane, tests it before it gets requests, moves the requests with
  Istio VirtualService weights in steps, and then makes it permanent. A failed
  test or an unhealthy new version sends every request back by itself.
  `rollback-image-upgrade` goes back at any time: in seconds while the old
  version still runs, and by rolling the previous version out again
  afterwards. The steps are scripts of their own: `start-image-upgrade`,
  `test-image-candidate`, `shift-image-traffic`, `set-image-traffic`,
  `promote-image-upgrade`, `get-image-upgrade-status`,
  `check-image-upgrade-prerequisites`.
- **A look before going back.** Requests are not sent back to a main lane
  that has no Ready pod while the new lane still answers (for example after
  an autoscaler scaled it to zero): the scripts stop with exit code 15 and
  change nothing. `--force` on `rollback-image-upgrade` and
  `set-image-traffic` goes on anyway. `check-image-upgrade-prerequisites`
  warns when an autoscaler scales the service.
- `run-image-upgrade-tests` (in `scripts/42-testing`): a drill that upgrades a
  service and brings it back on a test cluster, to prove the process with
  your own mesh.
- Guide 46 (Image List and Upgrades) with three diagrams, example 23, a
  section in the quick start, and an entry in the operational runbook.
- Unit tests for the new scripts in Bash and PowerShell (23 cases each) and
  ten chart tests for the second lane.
- **A tutorial with the raw commands** (`learn/TUTORIAL.md`, and the same as
  one page: `learn/tutorial.html`). It starts with one example that is typed
  from start to finish - build an image, run it in a kind cluster, break it,
  find the cause, go back, upgrade, clean up - and continues with 22 chapters:
  a picture to hold on to, background, the commands of `kubectl`, `helm`,
  `az`, `kind` and `istioctl`, options with their good and bad sides, good
  habits, and 115 "fix-it cards" (a problem, how to look at it, how to fix
  it). Every step that uses `docker` is also shown for **Podman**.
- **A quiz** (`learn/quiz.html`): the 115 fix-it cards as questions, as a
  short exam (44 questions), a full exam or practice by area. The hint shows
  the commands to look with and, asked a second time, the steps that fix the
  problem - always typed by hand, never a toolkit script. The score is kept
  in the browser's local storage. 75% right in an exam gives a certificate
  with the name, to print (one landscape page) or to download as a PNG.
- Both pages are static: Tailwind CSS 4.3.5 is compiled into them, the script
  is plain JavaScript, nothing is loaded from the network.
  `tools/build-learn.py` builds the three files from `learn/content` and
  refuses a command that names a toolkit script, a `docker` step without a
  Podman version and a question without four options; `--verify-tools`
  compares every `kubectl`, `helm` and `docker` line with the built-in help
  of the installed tools.
  `tests/learn/browser-test.js` tests the pages in a headless browser.

### Changed

- `deploy-java-*`: `--tag` is optional now; without it the version of the
  image list is deployed. After a deployment with another tag the script
  names the command that records it in the list.
- The setting `IMAGE_LIST_FILE` (empty = `config/images.yaml`).
- `tests/parity/compare.sh` no longer reports the time stamp that Helm prints
  as a difference between the two shells.
- The stand-in tools of the unit tests can give single calls their own
  answers (`TK_MOCK_RULES`).

### Fixed

- The help of 49 scripts ended the line "Possible downtime" with two periods.
  Only the help text changed; what the scripts do is the same.
- The troubleshooting guide (Word) said that every script in its first-aid
  tables only reads. Five of them change something; they are marked now.
- The help of eight scripts that have no dry run named `--dry-run` under
  "Expected output". It now says that the script has no dry run.

### Known limits

- The tutorial's `podman`, `kind`, `az` and `istioctl` commands were written
  from the current documentation and were not run: those tools were not
  available in the test environment. Its `kubectl`, `helm` and `docker` lines
  were compared with the help of kubectl 1.38.0, Helm 4.3.3 and the Docker
  client 29.10.2 (sub-commands and flags), but no Docker engine ran, so no
  image was built. The two pages were tested in Chromium only. The Word and
  PDF guides do not mention the tutorial and the quiz yet.
- The route switch was tested against the Kubernetes API of a simulated
  cluster with the real Istio resource definitions: the VirtualServices
  really change, in Bash and in PowerShell. No Istio proxy carried requests,
  so the effect on live traffic is NOT TESTED. See `TEST-RESULTS.md`.
- Only services installed with the chart `helm/java-application` are upgraded
  with two lanes, and only plain HTTP routes are changed. Routes with subsets
  or several destinations are left alone and named in a warning.
- The new lane is not autoscaled during an upgrade, and an autoscaler of the
  main lane makes it smaller while it gets fewer requests. Hold the size with
  `pause-scaled-object` for a long upgrade.
- A tool that keeps VirtualServices equal to a repository (Argo CD, Flux)
  must be paused for these routes during an upgrade.

## 1.0.0 - 2026-12-28

First release.

### Added

- 1028 task scripts in 49 categories, each as `.sh`, `.ps1` and `.bat`,
  generated from `registry/*.yaml` by `tools/generate.py`.
- Shared libraries for Bash (3.2 and newer) and PowerShell (5.1 and 7), with a
  common help system, argument validation, profiles, output formats (table,
  text, JSON, YAML, CSV, Markdown, HTML) and exit codes 0 to 20.
- Profiles for `kind`, `docker-desktop`, `aks`, `generic`, `onprem` and
  `airgap`; pinned component versions in `config/versions.yaml`.
- Nine Helm charts: `java-application`, `keycloak`, `keycloak-realm`,
  `postgresql`, `istio-gateway-config`, `istio-routing`, `istio-security`,
  `keda-scaling`, `monitoring` - with unit tests.
- Seven Java 25 Spring Boot applications: `java-home`, `java-web-client`,
  `java-api-server`, `java-service-client`, `java-admin`, `java-mtls-server`,
  `java-mtls-client`.
- Orchestration scripts with `--start-at`, `--stop-after`, `--skip` and
  `--resume`: `run-basic-demo` to `run-complete-demo` (36 steps).
- 22 examples with five steps each; 45 guides; the Prometheus query guide with
  41 explained queries; 29 Mermaid diagrams.
- Test suites (`run-unit-tests`, `run-helm-tests`, `run-cross-platform-tests`,
  `run-java-tests`, `run-integration-tests`, `run-security-tests`,
  `run-sso-tests`, `run-mtls-tests`, `run-keda-tests`, `run-all-tests`), Bats
  and PowerShell tests with stand-ins for kubectl, helm, docker and az, and
  Playwright browser tests.
- CI pipelines for GitHub Actions, Azure DevOps and Jenkins.
- Air-gap support: lists, downloads, image archives, mirroring, bundles with
  checksums.

### Known limits of this release

- Not yet run on Windows, on macOS, against a live Istio, Keycloak, KEDA or
  Prometheus, on Azure AKS; the Java applications were not compiled and the
  browser tests and CI pipelines were not run. See `TEST-RESULTS.md`.
