# Compatibility Matrix

> Which versions the toolkit installs and uses, and how to change one safely.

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

Every component of the platform has a version, and not every version works with every other. This guide lists the versions the toolkit pins, and the rules between them.

## 2. Why it matters

"Latest" changes under your feet. A platform installed today and again next month would differ, and a fault could not be traced to a change. Pinned versions make an installation repeatable.

## 3. How it works

All versions live in one file: `config/versions.yaml`. The install scripts, the air-gap scripts and this guide all read it. Each version was checked against the official compatibility pages on the date written in the file; `VERSION-MATRIX.md` lists the source of every line.

The main rules: `kubectl` within one minor version of the cluster; the Kubernetes version inside the range that Istio, KEDA and cert-manager support; a Java 25 runtime for the applications.

## 4. Grocery store analogy

Optional components are like extra counters a store may add (a coffee bar, a pharmacy): useful, but the store runs without them.

## 5. School analogy

Optional components are like after-school clubs: useful, but the school runs without them.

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

- The toolkit folder. No cluster is needed to read the matrix.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Read the current list: `get-version-matrix`.
2. Compare with your tools and cluster: `check-version-compatibility`.
3. To change a version: edit `config/versions.yaml`, read the release notes of that component, run `check-version-compatibility`, and try it in a test cluster first.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Show the pinned version of every component the toolkit installs or uses | `./scripts/47-airgap/get-version-matrix.sh` | `scripts\47-airgap\get-version-matrix.bat` |
| Check that the installed tools and the cluster fit the pinned, tested versions | `./scripts/00-prerequisites/check-version-compatibility.sh` | `scripts\00-prerequisites\check-version-compatibility.bat` |
| List every tool the toolkit can use, with installed version, minimum version and status | `./scripts/00-prerequisites/get-tool-versions.sh` | `scripts\00-prerequisites\get-tool-versions.bat` |
| Show the kubectl client version and the cluster (server) version | `./scripts/02-cluster/get-cluster-version.sh` | `scripts\02-cluster\get-cluster-version.bat` |
| Show the Istio version of the control plane, the gateways and this computer's istioctl | `./scripts/20-istio/get-istio-version.sh` | `scripts\20-istio\get-istio-version.bat` |
| Show the KEDA version - the images that run and the pinned version of this toolkit | `./scripts/32-keda/get-keda-version.sh` | `scripts\32-keda\get-keda-version.bat` |
| Show the Keycloak version - the image of the workload and what the running server reports | `./scripts/24-keycloak/get-keycloak-version.sh --namespace demo` | `scripts\24-keycloak\get-keycloak-version.bat --namespace demo` |
| List the Helm charts (name, version, repository) that an installation needs | `./scripts/47-airgap/list-required-charts.sh` | `scripts\47-airgap\list-required-charts.bat` |
| List the container images an installation needs - the pinned ones and, with --chart-dir, the images inside downloaded charts | `./scripts/47-airgap/list-required-images.sh` | `scripts\47-airgap\list-required-images.bat` |

### Pinned versions

From `config/versions.yaml`, verified on the date in that file. The source of every line is in `VERSION-MATRIX.md`.

| Component | Field | Value |
|---|---|---|
| toolkit | version | `1.0.0` |
| toolkit | verified | `2026-12-28` |
| kubernetes | version | `1.36` |
| kubernetes | tested_range | `1.34 - 1.36` |
| kubernetes | latest_upstream | `1.38.0` |
| kubernetes | note | `1.36 is the AKS default and lies inside the documented ranges of Istio 1.32, KEDA 2.21, cert-manager 1.22 and Helm 4.3.` |
| kubectl | version | `1.36.8` |
| kubectl | rule | `within one minor version of the cluster` |
| helm | version | `4.3.3` |
| helm | minimum | `3.14.0` |
| helm | note | `Scripts detect Helm 3 or 4 and choose --atomic or --rollback-on-failure accordingly.` |
| kind | version | `0.33.0` |
| kind | node_image | `kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5` |
| kind | note | `Default node image of kind v0.33.0. For Kubernetes 1.36 use the 1.36 image listed in the kind release notes.` |
| kubelogin | version | `0.2.23` |
| azure_cli | version | `2.94.1` |
| gateway_api | version | `v1.6.1` |
| gateway_api | note | `Version supported by Istio 1.32 (istio.io supported releases).` |
| istio | version | `1.32.2` |
| istio | chart | `base` |
| istio | chart_version | `1.32.2` |
| istio | repo_name | `istio` |
| istio | repo_url | `https://istio-release.storage.googleapis.com/charts` |
| istio | release | `istio-base` |
| istio | namespace | `istio-system` |
| istio | namespace_key | `ISTIO_NAMESPACE` |
| istio | k8s | `1.33 - 1.37` |
| istiod | version | `1.32.2` |
| istiod | chart | `istiod` |
| istiod | chart_version | `1.32.2` |
| istiod | repo_name | `istio` |
| istiod | repo_url | `https://istio-release.storage.googleapis.com/charts` |
| istiod | release | `istiod` |
| istiod | namespace | `istio-system` |
| istiod | namespace_key | `ISTIO_NAMESPACE` |
| istio_gateway | version | `1.32.2` |
| istio_gateway | chart | `gateway` |
| istio_gateway | chart_version | `1.32.2` |
| istio_gateway | repo_name | `istio` |
| istio_gateway | repo_url | `https://istio-release.storage.googleapis.com/charts` |
| istio_gateway | release | `istio-ingressgateway` |
| istio_gateway | namespace | `istio-ingress` |
| istio_gateway | namespace_key | `ISTIO_GATEWAY_NAMESPACE` |
| istio_cni | version | `1.32.2` |
| istio_cni | chart | `cni` |
| istio_cni | chart_version | `1.32.2` |
| istio_cni | repo_name | `istio` |
| istio_cni | repo_url | `https://istio-release.storage.googleapis.com/charts` |
| istio_cni | release | `istio-cni` |
| istio_cni | namespace | `istio-system` |
| ztunnel | version | `1.32.2` |
| ztunnel | chart | `ztunnel` |
| ztunnel | chart_version | `1.32.2` |
| ztunnel | repo_name | `istio` |
| ztunnel | repo_url | `https://istio-release.storage.googleapis.com/charts` |
| ztunnel | release | `ztunnel` |
| ztunnel | namespace | `istio-system` |
| keda | version | `2.21.2` |
| keda | chart | `keda` |
| keda | chart_version | `2.21.2` |
| keda | repo_name | `kedacore` |
| keda | repo_url | `https://kedacore.github.io/charts` |
| keda | release | `keda` |
| keda | namespace | `keda` |
| keda | namespace_key | `KEDA_NAMESPACE` |
| keda | k8s | `1.34 - 1.36` |
| keda_http | version | `0.16.0` |
| keda_http | chart | `keda-add-ons-http` |
| keda_http | chart_version | `0.16.0` |
| keda_http | repo_name | `kedacore` |
| keda_http | repo_url | `https://kedacore.github.io/charts` |
| keda_http | release | `keda-http-add-on` |
| keda_http | namespace | `keda` |
| keda_http | namespace_key | `KEDA_NAMESPACE` |
| keycloak | version | `26.8.4` |
| keycloak | image | `quay.io/keycloak/keycloak:26.8.4` |
| keycloak | chart | `keycloak` |
| keycloak | chart_version | `1.0.0` |
| keycloak | release | `keycloak` |
| keycloak | namespace | `identity` |
| keycloak | namespace_key | `KEYCLOAK_NAMESPACE` |
| keycloak | note | `Installed with the chart in helm/keycloak (official image). Tested database: PostgreSQL 18.` |
| postgresql | version | `18.7` |
| postgresql | image | `postgres:18.7` |
| postgresql | chart | `postgresql` |
| postgresql | chart_version | `1.0.0` |
| postgresql | release | `postgresql` |
| postgresql | namespace | `database` |
| postgresql | namespace_key | `POSTGRES_NAMESPACE` |
| postgresql | note | `Installed with the chart in helm/postgresql (Docker Official Image).` |
| java | version | `25` |
| java | jdk_build | `25.0.5.1+2` |
| java | build_image | `eclipse-temurin:25.0.5.1_2-jdk-noble` |
| java | runtime_image | `eclipse-temurin:25.0.5.1_2-jre-noble` |
| spring_boot | version | `4.2.1` |
| spring_boot | java_range | `17 - 27` |
| spring_boot | spring_framework | `7.1.x` |
| spring_boot | spring_security | `7.2.1` |
| spring_boot | micrometer | `1.18.1` |
| maven | version | `3.9.16` |
| maven | wrapper | `3.3.4` |
| maven | minimum | `3.6.3` |
| cert_manager | version | `1.22.0` |
| cert_manager | chart | `cert-manager` |
| cert_manager | chart_version | `v1.22.0` |
| cert_manager | repo_name | `jetstack` |
| cert_manager | repo_url | `https://charts.jetstack.io` |
| cert_manager | release | `cert-manager` |
| cert_manager | namespace | `cert-manager` |
| cert_manager | namespace_key | `CERT_MANAGER_NAMESPACE` |
| cert_manager | k8s | `1.34 - 1.38` |
| prometheus | version | `0.96.0` |
| prometheus | chart | `kube-prometheus-stack` |
| prometheus | chart_version | `96.11.1` |
| prometheus | repo_name | `prometheus-community` |
| prometheus | repo_url | `https://prometheus-community.github.io/helm-charts` |
| prometheus | release | `monitoring` |
| prometheus | namespace | `monitoring` |
| prometheus | namespace_key | `MONITORING_NAMESPACE` |
| prometheus | note | `kube-prometheus-stack 96.11.1 ships Prometheus Operator v0.96.0, Prometheus, Alertmanager and Grafana.` |
| grafana | version | `13.4.1` |
| grafana | chart | `grafana` |
| grafana | chart_version | `15.7.0` |
| grafana | repo_name | `grafana-community` |
| grafana | repo_url | `https://grafana-community.github.io/helm-charts` |
| grafana | release | `grafana` |
| grafana | namespace | `monitoring` |
| grafana | namespace_key | `MONITORING_NAMESPACE` |
| grafana | note | `Standalone Grafana. Skip it when kube-prometheus-stack (which bundles Grafana) is installed.` |
| kiali | version | `2.36.1` |
| kiali | chart | `kiali-server` |
| kiali | chart_version | `2.36.1` |
| kiali | repo_name | `kiali` |
| kiali | repo_url | `https://kiali.org/helm-charts` |
| kiali | release | `kiali-server` |
| kiali | namespace | `istio-system` |
| kiali | namespace_key | `ISTIO_NAMESPACE` |
| jaeger | version | `2.23.0` |
| jaeger | chart | `jaeger` |
| jaeger | chart_version | `4.21.0` |
| jaeger | repo_name | `jaegertracing` |
| jaeger | repo_url | `https://jaegertracing.github.io/helm-charts` |
| jaeger | release | `jaeger` |
| jaeger | namespace | `monitoring` |
| jaeger | namespace_key | `MONITORING_NAMESPACE` |
| opentelemetry | version | `0.165.0` |
| opentelemetry | chart | `opentelemetry-operator` |
| opentelemetry | chart_version | `0.132.0` |
| opentelemetry | repo_name | `open-telemetry` |
| opentelemetry | repo_url | `https://open-telemetry.github.io/opentelemetry-helm-charts` |
| opentelemetry | release | `opentelemetry-operator` |
| opentelemetry | namespace | `monitoring` |
| opentelemetry | namespace_key | `MONITORING_NAMESPACE` |
| opentelemetry | java_agent | `2.34.0` |
| opentelemetry_collector | version | `0.167.0` |
| opentelemetry_collector | chart | `opentelemetry-collector` |
| opentelemetry_collector | chart_version | `0.185.0` |
| opentelemetry_collector | repo_name | `open-telemetry` |
| opentelemetry_collector | repo_url | `https://open-telemetry.github.io/opentelemetry-helm-charts` |
| opentelemetry_collector | release | `opentelemetry-collector` |
| opentelemetry_collector | namespace | `monitoring` |
| opentelemetry_collector | namespace_key | `MONITORING_NAMESPACE` |
| oauth2_proxy | version | `7.15.6` |
| oauth2_proxy | chart | `oauth2-proxy` |
| oauth2_proxy | chart_version | `10.7.4` |
| oauth2_proxy | repo_name | `oauth2-proxy` |
| oauth2_proxy | repo_url | `https://oauth2-proxy.github.io/manifests` |
| oauth2_proxy | release | `oauth2-proxy` |
| oauth2_proxy | namespace | `identity` |
| oauth2_proxy | namespace_key | `KEYCLOAK_NAMESPACE` |
| postgres_exporter | version | `0.21.1` |
| postgres_exporter | chart | `prometheus-postgres-exporter` |
| postgres_exporter | chart_version | `8.4.1` |
| postgres_exporter | repo_name | `prometheus-community` |
| postgres_exporter | repo_url | `https://prometheus-community.github.io/helm-charts` |
| postgres_exporter | release | `postgres-exporter` |
| postgres_exporter | namespace | `database` |
| postgres_exporter | namespace_key | `POSTGRES_NAMESPACE` |
| metrics_server | version | `0.9.0` |
| metrics_server | chart | `metrics-server` |
| metrics_server | chart_version | `3.14.0` |
| metrics_server | repo_name | `metrics-server` |
| metrics_server | repo_url | `https://kubernetes-sigs.github.io/metrics-server/` |
| metrics_server | release | `metrics-server` |
| metrics_server | namespace | `kube-system` |
| metrics_server | selector | `app.kubernetes.io/name=metrics-server` |
| metrics_server | docs | `https://kubernetes-sigs.github.io/metrics-server/` |
| external_secrets | version | `3.0.0` |
| external_secrets | chart | `external-secrets` |
| external_secrets | chart_version | `3.0.0` |
| external_secrets | repo_name | `external-secrets` |
| external_secrets | repo_url | `https://charts.external-secrets.io` |
| external_secrets | release | `external-secrets` |
| external_secrets | namespace | `external-secrets` |
| external_secrets | selector | `app.kubernetes.io/instance=external-secrets` |
| external_secrets | docs | `https://external-secrets.io/latest/` |
| keyvault_csi | version | `1.8.2` |
| keyvault_csi | chart | `csi-secrets-store-provider-azure` |
| keyvault_csi | chart_version | `1.8.2` |
| keyvault_csi | repo_name | `csi-secrets-store-provider-azure` |
| keyvault_csi | repo_url | `https://azure.github.io/secrets-store-csi-driver-provider-azure/charts` |
| keyvault_csi | release | `csi-secrets-store-provider-azure` |
| keyvault_csi | namespace | `kube-system` |
| keyvault_csi | selector | `app.kubernetes.io/instance=csi-secrets-store-provider-azure` |
| keyvault_csi | docs | `https://azure.github.io/secrets-store-csi-driver-provider-azure/docs/` |
| rabbitmq | version | `4.4.2` |
| rabbitmq | image | `rabbitmq:4.4.2-management-alpine` |
| rabbitmq | chart | `rabbitmq` |
| rabbitmq | chart_version | `1.0.0` |
| rabbitmq | release | `rabbitmq` |
| rabbitmq | namespace | `messaging` |
| rabbitmq | namespace_key | `MESSAGING_NAMESPACE` |
| rabbitmq | selector | `app.kubernetes.io/name=rabbitmq` |
| rabbitmq | docs | `https://www.rabbitmq.com/docs` |
| rabbitmq | note | `Installed from a manifest by install-rabbitmq (Docker Official Image, management plugin included).` |
| strimzi | version | `1.4.0` |
| strimzi | chart | `strimzi-kafka-operator` |
| strimzi | chart_version | `1.4.0` |
| strimzi | repo_name | `strimzi` |
| strimzi | repo_url | `https://strimzi.io/charts/` |
| strimzi | release | `strimzi` |
| strimzi | namespace | `kafka` |
| strimzi | selector | `name=strimzi-cluster-operator` |
| strimzi | docs | `https://strimzi.io/documentation/` |
| kafka | version | `4.4.0` |
| kafka | note | `Default Kafka version of Strimzi 1.4.0; created as a Kafka resource by install-kafka.` |
| kafka | namespace | `kafka` |
| redis | version | `8.12.2` |
| redis | image | `redis:8.12.2-alpine` |
| redis | namespace | `cache` |
| redis | docs | `https://redis.io/docs/latest/` |
| loki | version | `3.7.11` |
| loki | chart | `loki` |
| loki | chart_version | `22.8.0` |
| loki | repo_name | `grafana-community` |
| loki | repo_url | `https://grafana-community.github.io/helm-charts` |
| loki | release | `loki` |
| loki | namespace | `monitoring` |
| loki | selector | `app.kubernetes.io/instance=loki` |
| loki | docs | `https://grafana.com/docs/loki/latest/` |
| tempo | version | `3.1.2` |
| tempo | chart | `tempo` |
| tempo | chart_version | `3.2.2` |
| tempo | repo_name | `grafana-community` |
| tempo | repo_url | `https://grafana-community.github.io/helm-charts` |
| tempo | release | `tempo` |
| tempo | namespace | `monitoring` |
| tempo | selector | `app.kubernetes.io/instance=tempo` |
| tempo | docs | `https://grafana.com/docs/tempo/latest/` |
| argocd | version | `3.6.7` |
| argocd | chart | `argo-cd` |
| argocd | chart_version | `10.20.14` |
| argocd | repo_name | `argo` |
| argocd | repo_url | `https://argoproj.github.io/argo-helm` |
| argocd | release | `argocd` |
| argocd | namespace | `argocd` |
| argocd | selector | `app.kubernetes.io/part-of=argocd` |
| argocd | docs | `https://argo-cd.readthedocs.io/en/stable/` |
| jenkins | version | `2.580.3` |
| jenkins | chart | `jenkins` |
| jenkins | chart_version | `5.16.3` |
| jenkins | repo_name | `jenkins` |
| jenkins | repo_url | `https://charts.jenkins.io` |
| jenkins | release | `jenkins` |
| jenkins | namespace | `jenkins` |
| jenkins | selector | `app.kubernetes.io/instance=jenkins` |
| jenkins | docs | `https://www.jenkins.io/doc/book/installing/kubernetes/` |
| opensearch | version | `3.10.1` |
| opensearch | chart | `opensearch` |
| opensearch | chart_version | `3.11.0` |
| opensearch | repo_name | `opensearch` |
| opensearch | repo_url | `https://opensearch-project.github.io/helm-charts/` |
| opensearch | release | `opensearch` |
| opensearch | namespace | `logging` |
| opensearch | selector | `app.kubernetes.io/instance=opensearch` |
| opensearch | docs | `https://docs.opensearch.org/latest/install-and-configure/install-opensearch/helm/` |
| openldap | version | `2.6.9` |
| openldap | chart | `openldap-stack-ha` |
| openldap | chart_version | `4.3.3` |
| openldap | repo_name | `helm-openldap` |
| openldap | repo_url | `https://jp-gouin.github.io/helm-openldap/` |
| openldap | release | `openldap` |
| openldap | namespace | `identity` |
| openldap | selector | `app.kubernetes.io/instance=openldap` |
| openldap | docs | `https://github.com/jp-gouin/helm-openldap` |
| images | curl | `curlimages/curl:8.24.0` |
| images | busybox | `busybox:1.37.0` |
| images | netshoot | `nicolaka/netshoot:v0.17` |
| images | postgres | `postgres:18.7` |
| images | rabbitmq | `rabbitmq:4.4.2-management-alpine` |
| images | keycloak | `quay.io/keycloak/keycloak:26.8.4` |
| images | java_build | `eclipse-temurin:25.0.5.1_2-jdk-noble` |
| images | java_runtime | `eclipse-temurin:25.0.5.1_2-jre-noble` |
| images | registry | `registry:3.1.5` |
| test_tools | shellcheck | `0.11.0` |
| test_tools | bats | `1.14.0` |
| test_tools | pester | `5.7 or newer (6.3.0 current)` |
| test_tools | psscriptanalyzer | `1.25.0` |
| test_tools | kubeconform | `0.8.0` |
| test_tools | helm_unittest | `1.2.1` |
| test_tools | playwright | `1.66.1` |

## 11. Explanation of every command

### `get-version-matrix`

Show the pinned version of every component the toolkit installs or uses.

A recipe lists exact amounts: 200 grams of flour, not 'some flour'. This table is the exact list of ingredients of the platform: which version of every part is installed. Nothing uses 'latest'.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/get-version-matrix.sh --output markdown`

### `check-version-compatibility`

Check that the installed tools and the cluster fit the pinned, tested versions.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script inspects the required tools and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get crd gateways.gateway.networking.k8s.io`
  - `kubectl get crd gateways.gateway.networking.k8s.io -o jsonpath={.metadata.annotations.gateway\.networking\.k8s\.io/bundle-version}`
- **Another example:** `./scripts/00-prerequisites/check-version-compatibility.sh --output json`

### `get-tool-versions`

List every tool the toolkit can use, with installed version, minimum version and status.

Before a grocery store can open, the lights, the tills and the scales must work. Prerequisites are the tools this toolkit needs before it can do anything. This script reads the current required tools and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/00-prerequisites/get-tool-versions.sh --output json`

### `get-cluster-version`

Show the kubectl client version and the cluster (server) version.

A cluster is like the whole grocery store: many departments working together under one roof. This script reads the current cluster parts and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **Another example:** `./scripts/02-cluster/get-cluster-version.sh --output json`

### `get-istio-version`

Show the Istio version of the control plane, the gateways and this computer's istioctl.

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script reads the current Istio components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments --all-namespaces --selector=app=istiod -o go-template=<fields>`
  - `kubectl get pods --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o go-template=<fields>`
  - `helm list --all-namespaces --filter=istio --no-headers`
- **Another example:** `./scripts/20-istio/get-istio-version.sh --output json`

### `get-keda-version`

Show the KEDA version - the images that run and the pinned version of this toolkit.

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script reads the current KEDA components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments --all-namespaces --selector=app in (keda-operator,keda-operator-metrics-apiserver,keda-admission-webhooks) -o go-template=<fields>`
  - `helm list --all-namespaces --filter=keda --no-headers`
- **Another example:** `./scripts/32-keda/get-keda-version.sh --output json`

### `get-keycloak-version`

Show the Keycloak version - the image of the workload and what the running server reports.

Keycloak is like the employee identification office: it checks who you are once and hands out the badges every department trusts. This script reads the current Keycloak servers and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>`
  - `helm list --namespace=<ns> --filter=keycloak --no-headers`
- **Another example:** `./scripts/24-keycloak/get-keycloak-version.sh --namespace demo --output json`

### `list-required-charts`

List the Helm charts (name, version, repository) that an installation needs.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script lists the offline artifacts that exist right now.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/list-required-charts.sh --output csv --output-file ./output/required-charts.csv`

### `list-required-images`

List the container images an installation needs - the pinned ones and, with --chart-dir, the images inside downloaded charts.

An air-gapped cluster is like a store on an island with no delivery road: everything it needs must be packed on a boat in advance. This script lists the offline artifacts that exist right now.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/47-airgap/list-required-images.sh --output csv --output-file ./output/required-images.csv`

## 12. Expected output

| Script | What you should see |
|---|---|
| `get-version-matrix` | The requested information on standard output. Progress and hints go to standard error. |
| `check-version-compatibility` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-tool-versions` | One row per tool. STATUS is OK, TOO-OLD, MISSING (required tool absent) or NOT-INSTALLED (optional tool absent). |
| `get-cluster-version` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-istio-version` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-keda-version` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-keycloak-version` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `list-required-charts` | The requested information on standard output. Progress and hints go to standard error. |
| `list-required-images` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/00-prerequisites/check-version-compatibility.sh` - Check that the installed tools and the cluster fit the pinned, tested versions.
- `./scripts/47-airgap/get-version-matrix.sh` - Show the pinned version of every component the toolkit installs or uses.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Upgrading everything at once. | Upgrade one component, test, then the next. |
| Skipping minor versions of Kubernetes or Istio. | Both support upgrades one minor version at a time. |
| Using `latest` anywhere. | It is not a version. The toolkit refuses it for images it builds and never uses it for images it installs. |
| Trusting this table forever. | Versions age. Check the official pages again before a real installation. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A chart refuses the cluster version. | `check-version-compatibility` |
| `kubectl` warns about version skew. | `check-kubectl` |
| A custom resource version is not served. | `get-cluster-api-versions` |
| You need the list for an offline bundle. | `list-required-charts` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Old versions stop getting security fixes. Plan upgrades; do not wait for an incident.
- Pin images by tag, and by digest where you can.
- Read release notes for security-relevant changes before upgrading.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Nothing to clean up.

## 18. Official links

- <https://learn.microsoft.com/azure/aks/supported-kubernetes-versions>
- <https://www.keycloak.org/downloads>
- <https://keda.sh/docs/latest/operate/cluster/>
- <https://kubernetes.io/releases/>
- <https://helm.sh/docs/topics/registries/>
- <https://docs.docker.com/reference/cli/docker/image/save/>
- <https://istio.io/latest/docs/setup/install/helm/>
- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>
- <https://kubernetes.io/docs/concepts/overview/components/>

---

Next: [Azure Cost Considerations](42-Azure-Cost-Considerations.md) - Back to the [list of guides](README.md).
