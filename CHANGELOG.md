# Changelog

All notable changes to this toolkit are written here, newest first.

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
