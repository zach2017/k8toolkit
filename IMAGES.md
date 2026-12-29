# Image list

Which image version every service runs, and which versions the platform is pinned to.

> This page is a copy for reading. The list itself is [`config/images.yaml`](config/images.yaml) (your services) and
> [`config/versions.yaml`](config/versions.yaml) (the platform). After a version changed, write the page again with
> `python3 tools/build-images-doc.py`.

The scripts give the live answers:

| Question | Script |
|---|---|
| What does the list say? | `scripts/49-image-upgrades/list-images` |
| What do the pods really run? | `scripts/49-image-upgrades/get-running-images` |
| Do list and cluster agree? | `scripts/49-image-upgrades/compare-images` |
| Bring a service to a new version, without downtime | `scripts/49-image-upgrades/upgrade-image --name SERVICE --tag VERSION` |
| Go back | `scripts/49-image-upgrades/rollback-image-upgrade --name SERVICE` |

How the upgrade works is explained in [docs/46-Image-List-and-Upgrades.md](docs/46-Image-List-and-Upgrades.md).

## Your services

From `config/images.yaml`. "Version in use" is what `upgrade-image` rolled out last; "version before" is where `rollback-image-upgrade` goes back to.

| Service | Image | Version in use | Version before | Namespace | How it is upgraded | Steps (% of requests) |
|---|---|---|---|---|---|---|
| `java-home` | `java-home` | 1.0.0 | - | DEMO_NAMESPACE | two lanes, requests moved by Istio | 10,50,100 |
| `java-api-server` | `java-api-server` | 1.0.0 | - | DEMO_NAMESPACE | two lanes, requests moved by Istio | 10,50,100 |
| `java-web-client` | `java-web-client` | 1.0.0 | - | DEMO_NAMESPACE | two lanes, requests moved by Istio | 100 |
| `java-admin` | `java-admin` | 1.0.0 | - | DEMO_NAMESPACE | two lanes, requests moved by Istio | 100 |
| `java-service-client` | `java-service-client` | 1.0.0 | - | DEMO_NAMESPACE | pods replaced one by one | - |
| `java-mtls-server` | `java-mtls-server` | 1.0.0 | - | DEMO_NAMESPACE | pods replaced one by one | - |
| `java-mtls-client` | `java-mtls-client` | 1.0.0 | - | DEMO_NAMESPACE | pods replaced one by one | - |

A namespace in capital letters is the name of a profile setting: `DEMO_NAMESPACE` is `demo` unless your profile says otherwise.
An image without a registry gets the registry of your profile in front (`REGISTRY_HOST`).

## Platform images

Pinned in `config/versions.yaml`. Each has its own install or upgrade script.

| Component | Image | Version | Upgrade with |
|---|---|---|---|
| `keycloak` | `quay.io/keycloak/keycloak` | 26.8.4 | `upgrade-keycloak` |
| `postgresql` | `postgres` | 18.7 | `upgrade-postgresql` |
| `rabbitmq` | `rabbitmq` | 4.4.2-management-alpine | `install-rabbitmq` |
| `redis` | `redis` | 8.12.2-alpine | `install-redis` |

## Helper and base images

Helper images run the test pods of the toolkit. Base images are what the Java applications are built on (the Dockerfiles name them).

| Name | Kind | Image | Version |
|---|---|---|---|
| `curl` | helper | `curlimages/curl` | 8.24.0 |
| `busybox` | helper | `busybox` | 1.37.0 |
| `netshoot` | helper | `nicolaka/netshoot` | v0.17 |
| `java-build` | base | `eclipse-temurin` | 25.0.5.1_2-jdk-noble |
| `java-runtime` | base | `eclipse-temurin` | 25.0.5.1_2-jre-noble |
| `registry` | helper | `registry` | 3.1.5 |

## Components installed by a chart

For these the toolkit pins the **chart** version; the chart chooses the images. `get-running-images` shows the images that result in your cluster.

| Component | Chart | Chart version | Upgrade with |
|---|---|---|---|
| `istio` | `istio/base` | 1.32.2 | `upgrade-istio-base` |
| `istiod` | `istio/istiod` | 1.32.2 | `upgrade-istiod` |
| `istio-gateway` | `istio/gateway` | 1.32.2 | `upgrade-istio-gateway` |
| `istio-cni` | `istio/cni` | 1.32.2 | - |
| `ztunnel` | `istio/ztunnel` | 1.32.2 | - |
| `keda` | `kedacore/keda` | 2.21.2 | `upgrade-keda` |
| `keda-http` | `kedacore/keda-add-ons-http` | 0.16.0 | `upgrade-keda-http-addon` |
| `cert-manager` | `jetstack/cert-manager` | v1.22.0 | `install-cert-manager` |
| `prometheus` | `prometheus-community/kube-prometheus-stack` | 96.11.1 | `install-prometheus` |
| `grafana` | `grafana-community/grafana` | 15.7.0 | `install-grafana` |
| `kiali` | `kiali/kiali-server` | 2.36.1 | `install-kiali` |
| `jaeger` | `jaegertracing/jaeger` | 4.21.0 | `install-jaeger` |
| `opentelemetry` | `open-telemetry/opentelemetry-operator` | 0.132.0 | `install-opentelemetry` |
| `opentelemetry-collector` | `open-telemetry/opentelemetry-collector` | 0.185.0 | - |
| `oauth2-proxy` | `oauth2-proxy/oauth2-proxy` | 10.7.4 | `install-oauth2-proxy` |
| `postgres-exporter` | `prometheus-community/prometheus-postgres-exporter` | 8.4.1 | - |
| `metrics-server` | `metrics-server/metrics-server` | 3.14.0 | `install-metrics-server` |
| `external-secrets` | `external-secrets/external-secrets` | 3.0.0 | `upgrade-external-secrets` |
| `keyvault-csi` | `csi-secrets-store-provider-azure/csi-secrets-store-provider-azure` | 1.8.2 | `upgrade-keyvault-csi-provider` |
| `strimzi` | `strimzi/strimzi-kafka-operator` | 1.4.0 | `upgrade-strimzi` |
| `loki` | `grafana-community/loki` | 22.8.0 | `upgrade-loki` |
| `tempo` | `grafana-community/tempo` | 3.2.2 | `upgrade-tempo` |
| `argocd` | `argo/argo-cd` | 10.20.14 | `upgrade-argocd` |
| `jenkins` | `jenkins/jenkins` | 5.16.3 | `upgrade-jenkins` |
| `opensearch` | `opensearch/opensearch` | 3.11.0 | `upgrade-opensearch` |
| `openldap` | `helm-openldap/openldap-stack-ha` | 4.3.3 | `upgrade-openldap` |

## Rules

- A version is a fixed tag such as `1.0.1`. The tag `latest` is refused everywhere: nobody can say which build it is.
- One place per version: a service in `config/images.yaml`, a platform component in `config/versions.yaml`.
- Keep both files in version control. Then every version change has an author, a date and a way back.
- The list holds names and versions only - never a password.
