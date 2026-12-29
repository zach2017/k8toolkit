# Version matrix

> Every version the toolkit installs or expects, pinned in one file: `config/versions.yaml`. This page adds where each version was checked.

**Checked on 2026-12-28.** Versions age. Before a real installation, look at the official page of each component again and run `check-version-compatibility` against your cluster.

**Picture it:** a recipe that says "200 grams of flour", not "some flour". This page is the list of exact amounts - and the cookbook each amount was copied from.

## How the versions were checked

- Each version was read from the project's own release information: a release tag, the `Chart.yaml` of a chart in the project's Git repository, a compatibility page, or the Docker official-images library file.
- The files were read from GitHub. The chart repositories themselves (for example the Istio, KEDA and Prometheus community chart hosts) and Maven Central were **not reachable** from the build environment. So no third-party chart was downloaded or rendered, and no chart archive checksum was recorded. `download-required-charts` will tell you at once if a pinned chart version does not exist.
- The rules between the versions (which Kubernetes versions Istio, KEDA and cert-manager support) were read from the compatibility pages named below.

## The rules

| Rule | Why |
|---|---|
| `kubectl` within one minor version of the cluster | Kubernetes version skew policy |
| Kubernetes 1.36 (tested range 1.34 - 1.36) | 1.36 is the AKS default and lies inside the documented ranges of Istio 1.32, KEDA 2.21, cert-manager 1.22 and Helm 4.3. |
| Helm 4.3.3, at least 3.14.0 | Scripts detect Helm 3 or 4 and choose --atomic or --rollback-on-failure accordingly. |
| Java 25 for building and running the applications | Spring Boot 4.2.1 system requirements |
| No `latest` tag anywhere | A tag that moves cannot be reproduced or rolled back |

## Components

| Component | Version | Chart and chart version | Image | Checked against | Official page |
|---|---|---|---|---|---|
| kubernetes | 1.36 | - | - | Kubernetes release list; AKS supported-versions page and AKS release notes | <https://kubernetes.io/releases/> |
| kubectl | 1.36.8 | - | - | Kubernetes release list and version skew policy | <https://kubernetes.io/releases/version-skew-policy/> |
| helm | 4.3.3 | - | - | Helm release tags; go.mod of the release (Kubernetes client version); version skew page | <https://helm.sh/docs/topics/version_skew/> |
| kind | 0.33.0 | - | - | kind release notes; default node image constant in the source of the release | <https://kind.sigs.k8s.io/docs/user/quick-start/> |
| kubelogin | 0.2.23 | - | - | Azure/kubelogin release tags | <https://azure.github.io/kubelogin/> |
| azure-cli | 2.94.1 | - | - | Azure CLI release notes | <https://learn.microsoft.com/cli/azure/release-notes-azure-cli> |
| gateway-api | v1.6.1 | - | - | Istio supported-releases data (Gateway API version per Istio release) | <https://gateway-api.sigs.k8s.io/> |
| istio | 1.32.2 | `base` 1.32.2 (https://istio-release.storage.googleapis.com/charts) | - | Istio supported-releases page and its data file (supported Kubernetes versions) | <https://istio.io/latest/docs/releases/supported-releases/> |
| istiod | 1.32.2 | `istiod` 1.32.2 (https://istio-release.storage.googleapis.com/charts) | - | same as istio | <https://istio.io/latest/docs/setup/install/helm/> |
| istio-gateway | 1.32.2 | `gateway` 1.32.2 (https://istio-release.storage.googleapis.com/charts) | - | same as istio | <https://istio.io/latest/docs/setup/additional-setup/gateway/> |
| istio-cni | 1.32.2 | `cni` 1.32.2 (https://istio-release.storage.googleapis.com/charts) | - | same as istio (optional component) | <https://istio.io/latest/docs/setup/additional-setup/cni/> |
| ztunnel | 1.32.2 | `ztunnel` 1.32.2 (https://istio-release.storage.googleapis.com/charts) | - | same as istio (ambient mode; not used by the demonstration) | <https://istio.io/latest/docs/ambient/> |
| keda | 2.21.2 | `keda` 2.21.2 (https://kedacore.github.io/charts) | - | Chart.yaml in kedacore/charts; KEDA cluster compatibility page | <https://keda.sh/docs/latest/operate/cluster/> |
| keda-http | 0.16.0 | `keda-add-ons-http` 0.16.0 (https://kedacore.github.io/charts) | - | Chart.yaml and CRD of the HTTP add-on in kedacore/charts | <https://github.com/kedacore/http-add-on> |
| keycloak | 26.8.4 | `keycloak` 1.0.0 (in `helm/`) | `quay.io/keycloak/keycloak:26.8.4` | Keycloak release tag; option classes and pom.xml of that tag (configuration option names) | <https://www.keycloak.org/downloads> |
| postgresql | 18.7 | `postgresql` 1.0.0 (in `helm/`) | `postgres:18.7` | Docker official-images library file for postgres | <https://www.postgresql.org/support/versioning/> |
| java | 25 (Temurin 25.0.5.1+2) | - | - | Docker official-images library file for eclipse-temurin; Adoptium releases | <https://adoptium.net/temurin/releases/> |
| spring-boot | 4.2.1 | - | - | Spring Boot release tag: dependency versions (Spring Security, Micrometer, Thymeleaf) and system requirements | <https://docs.spring.io/spring-boot/system-requirements.html> |
| maven | 3.9.16 (wrapper scripts 3.3.4) | - | - | Maven release list; Maven Wrapper scripts as generated by the official plugin | <https://maven.apache.org/wrapper/> |
| cert-manager | 1.22.0 | `cert-manager` v1.22.0 (https://charts.jetstack.io) | - | cert-manager releases page (supported Kubernetes versions) | <https://cert-manager.io/docs/releases/> |
| prometheus | 0.96.0 | `kube-prometheus-stack` 96.11.1 (https://prometheus-community.github.io/helm-charts) | - | Chart.yaml of kube-prometheus-stack in prometheus-community/helm-charts | <https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack> |
| grafana | 13.4.1 | `grafana` 15.7.0 (https://grafana-community.github.io/helm-charts) | - | Chart.yaml and README of the Grafana chart | <https://grafana.com/docs/grafana/latest/setup-grafana/installation/helm/> |
| kiali | 2.36.1 | `kiali-server` 2.36.1 (https://kiali.org/helm-charts) | - | Chart.yaml of kiali-server; Kiali compatibility data and prerequisites page | <https://kiali.io/docs/installation/installation-guide/prerequisites/> |
| jaeger | 2.23.0 | `jaeger` 4.21.0 (https://jaegertracing.github.io/helm-charts) | - | Chart.yaml and templates of the Jaeger chart | <https://www.jaegertracing.io/docs/latest/deployment/kubernetes/> |
| opentelemetry | 0.165.0 | `opentelemetry-operator` 0.132.0 (https://open-telemetry.github.io/opentelemetry-helm-charts) | - | Chart.yaml of opentelemetry-operator | <https://opentelemetry.io/docs/platforms/kubernetes/operator/> |
| opentelemetry-collector | 0.167.0 | `opentelemetry-collector` 0.185.0 (https://open-telemetry.github.io/opentelemetry-helm-charts) | - | Chart.yaml of opentelemetry-collector | <https://opentelemetry.io/docs/platforms/kubernetes/helm/collector/> |
| oauth2-proxy | 7.15.6 | `oauth2-proxy` 10.7.4 (https://oauth2-proxy.github.io/manifests) | - | Chart.yaml of oauth2-proxy | <https://oauth2-proxy.github.io/oauth2-proxy/> |
| postgres-exporter | 0.21.1 | `prometheus-postgres-exporter` 8.4.1 (https://prometheus-community.github.io/helm-charts) | - | Chart.yaml of prometheus-postgres-exporter | <https://github.com/prometheus-community/postgres_exporter> |
| metrics-server | 0.9.0 | `metrics-server` 3.14.0 (https://kubernetes-sigs.github.io/metrics-server/) | - | Chart.yaml of metrics-server | <https://kubernetes-sigs.github.io/metrics-server/> |
| external-secrets | 3.0.0 | `external-secrets` 3.0.0 (https://charts.external-secrets.io) | - | Chart.yaml and stability/support page of External Secrets Operator | <https://external-secrets.io/latest/introduction/stability-support/> |
| keyvault-csi | 1.8.2 | `csi-secrets-store-provider-azure` 1.8.2 (https://azure.github.io/secrets-store-csi-driver-provider-azure/charts) | - | Chart.yaml of csi-secrets-store-provider-azure | <https://azure.github.io/secrets-store-csi-driver-provider-azure/> |
| rabbitmq | 4.4.2 | `rabbitmq` 1.0.0 (in `helm/`) | `rabbitmq:4.4.2-management-alpine` | Docker official-images library file for rabbitmq | <https://www.rabbitmq.com/release-information> |
| strimzi | 1.4.0 | `strimzi-kafka-operator` 1.4.0 (https://strimzi.io/charts/) | - | Strimzi release files (operator and default Kafka version) | <https://strimzi.io/downloads/> |
| kafka | 4.4.0 | - | - | Default Kafka version of the pinned Strimzi release | <https://strimzi.io/docs/operators/latest/overview> |
| redis | 8.12.2 | - | `redis:8.12.2-alpine` | Docker official-images library file for redis | <https://redis.io/docs/latest/operate/oss_and_stack/install/> |
| loki | 3.7.11 | `loki` 22.8.0 (https://grafana-community.github.io/helm-charts) | - | Chart.yaml of the Loki chart | <https://grafana.com/docs/loki/latest/setup/install/helm/> |
| tempo | 3.1.2 | `tempo` 3.2.2 (https://grafana-community.github.io/helm-charts) | - | Chart.yaml of the Tempo chart | <https://grafana.com/docs/tempo/latest/setup/helm-chart/> |
| argocd | 3.6.7 | `argo-cd` 10.20.14 (https://argoproj.github.io/argo-helm) | - | Chart.yaml of argo-cd in argoproj/argo-helm | <https://argo-cd.readthedocs.io/en/stable/operator-manual/installation/> |
| jenkins | 2.580.3 | `jenkins` 5.16.3 (https://charts.jenkins.io) | - | Chart.yaml of the Jenkins chart | <https://www.jenkins.io/doc/book/installing/kubernetes/> |
| opensearch | 3.10.1 | `opensearch` 3.11.0 (https://opensearch-project.github.io/helm-charts/) | - | Chart.yaml of the OpenSearch chart | <https://opensearch.org/docs/latest/install-and-configure/install-opensearch/helm/> |
| openldap | 2.6.9 | `openldap-stack-ha` 4.3.3 (https://jp-gouin.github.io/helm-openldap/) | - | Chart.yaml of openldap-stack-ha | <https://github.com/jp-gouin/helm-openldap> |

## Container images used directly

| Use | Image |
|---|---|
| curl | `curlimages/curl:8.24.0` |
| busybox | `busybox:1.37.0` |
| netshoot | `nicolaka/netshoot:v0.17` |
| postgres | `postgres:18.7` |
| rabbitmq | `rabbitmq:4.4.2-management-alpine` |
| keycloak | `quay.io/keycloak/keycloak:26.8.4` |
| java build | `eclipse-temurin:25.0.5.1_2-jdk-noble` |
| java runtime | `eclipse-temurin:25.0.5.1_2-jre-noble` |
| registry | `registry:3.1.5` |

Images inside third-party charts (Istio, KEDA, the monitoring stack) are pinned by the chart version. List them with `list-required-images --chart-dir` after `download-required-charts`.

## Tools for testing

| Tool | Version | Used by |
|---|---|---|
| shellcheck | 0.11.0 | `run-unit-tests` |
| bats | 1.14.0 | `run-unit-tests` |
| pester | 5.7 or newer (6.3.0 current) | `run-unit-tests` (PowerShell tests; a built-in runner is used without it) |
| psscriptanalyzer | 1.25.0 | `run-unit-tests` |
| kubeconform | 0.8.0 | `run-helm-tests` (schema validation) |
| helm-unittest | 1.2.1 | `run-helm-tests` |
| playwright | 1.66.1 | `tests/e2e` (checked against the npm registry on 2026-12-28) |

## Notes from the versions file

- **kubernetes:** 1.36 is the AKS default and lies inside the documented ranges of Istio 1.32, KEDA 2.21, cert-manager 1.22 and Helm 4.3.
- **helm:** Scripts detect Helm 3 or 4 and choose --atomic or --rollback-on-failure accordingly.
- **kind:** Default node image of kind v0.33.0. For Kubernetes 1.36 use the 1.36 image listed in the kind release notes.
- **gateway-api:** Version supported by Istio 1.32 (istio.io supported releases).
- **keycloak:** Installed with the chart in helm/keycloak (official image). Tested database: PostgreSQL 18.
- **postgresql:** Installed with the chart in helm/postgresql (Docker Official Image).
- **prometheus:** kube-prometheus-stack 96.11.1 ships Prometheus Operator v0.96.0, Prometheus, Alertmanager and Grafana.
- **grafana:** Standalone Grafana. Skip it when kube-prometheus-stack (which bundles Grafana) is installed.
- **rabbitmq:** Installed from a manifest by install-rabbitmq (Docker Official Image, management plugin included).
- **kafka:** Default Kafka version of Strimzi 1.4.0; created as a Kafka resource by install-kafka.

## How to change a version

1. Read the release notes of the component, especially breaking changes and security fixes.
2. Change the value in `config/versions.yaml`. Nothing else: the install scripts, the air-gap scripts and this page read that file.
3. Run `./scripts/00-prerequisites/check-version-compatibility.sh` and `python3 tools/build-version-matrix.py`.
4. Try the installation in a test cluster with `--dry-run`, then for real.
5. Upgrade one component at a time.

See also [docs/41-Compatibility-Matrix.md](docs/41-Compatibility-Matrix.md).
