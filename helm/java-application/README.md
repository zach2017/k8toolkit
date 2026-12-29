# java-application

One Helm chart for all seven Java 25 Spring Boot demonstration applications.

**In simple words:** a chart is a recipe with blanks. This recipe says how to
run one Java application in Kubernetes: how many copies, which image, which
ports, how to tell whether it is healthy. The blanks (values) say *which*
application. The same recipe therefore serves the home page, the web client,
the API server and the others.

## What it creates

| Object | When | Purpose |
|---|---|---|
| Deployment | always | runs the application pods (non-root, read-only file system) |
| Service | always | stable name; ports `http` (8080) and `http-management` (8081). An mTLS server (`mtls.role: server`) has `tls-app` (8443) instead of `http` |
| ServiceAccount | `serviceAccount.create` | the pod's identity (also its Istio identity) |
| PodDisruptionBudget | more than one replica | keeps one pod running during node maintenance |
| HorizontalPodAutoscaler | `autoscaling.enabled` | plain CPU autoscaling |
| ServiceMonitor | `metrics.serviceMonitor.enabled` | lets Prometheus scrape `/actuator/prometheus` |
| NetworkPolicy | `networkPolicy.enabled` | admits only the gateway and monitoring namespaces |

Istio routing, mTLS policies and KEDA scaling are **not** in this chart. They
live in `helm/istio-routing`, `helm/istio-security` and `helm/keda-scaling`,
so each layer can be switched on and explained separately.

## Install

```bash
scripts/16-helm/install-helm-chart.sh --namespace demo --release java-api-server \
    --chart ./helm/java-application \
    --values ./helm/java-application/values-kind.yaml \
    --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0
```

The `deploy-java-*` scripts in `scripts/30-java-deploy` do this with the right
values for each application.

## Important values

| Value | Default | Meaning |
|---|---|---|
| `image.repository`, `image.tag` | (required) | which image; `latest` is refused |
| `image.digest` | empty | pin the exact image bytes (`sha256:...`); wins over the tag |
| `replicaCount` | `1` | number of pods; set to `null` when KEDA owns the replica count |
| `service.port` / `service.managementPort` | `8080` / `8081` | application port / health and metrics port |
| `oidc.enabled`, `oidc.mode` | `false`, `client` | Keycloak login (`client`), token checking (`resource-server`) or `service-client` |
| `oidc.issuerUri` | empty | the public Keycloak realm URL, exactly as in the token's `iss` claim |
| `oidc.internalIssuerUri` | empty | how the pod reaches Keycloak inside the cluster |
| `oidc.existingSecret` | empty | Secret with the key `client-secret`; never put the secret in values |
| `mtls.enabled`, `mtls.existingSecret` | `false` | application-managed mutual TLS; Secret keys `tls.crt`, `tls.key`, `ca.crt` |
| `mtls.role`, `mtls.port` | `server`, `8443` | `server`: the application's only port is HTTPS on `mtls.port` and requires a client certificate. `client`: plain port 8080, presents a certificate when it calls out |
| `resources` | 100m / 256Mi, limit 512Mi | CPU request, memory request and limit (no CPU limit on purpose) |
| `autoscaling.enabled` | `false` | CPU autoscaling; never together with a KEDA ScaledObject |

Environment files: `values-kind.yaml`, `values-docker-desktop.yaml`, `values-aks.yaml`.
`values.schema.json` rejects wrong types, `latest` tags and insecure settings.

## Security defaults

* runs as user 10001, never as root; no privilege escalation; all capabilities dropped
* read-only root file system (a writable `/tmp` is mounted)
* no Kubernetes API token is mounted
* secrets come from Kubernetes Secrets that already exist

These settings satisfy the Kubernetes `restricted` Pod Security level.

## Test

```bash
scripts/16-helm/lint-helm-chart.sh --chart ./helm/java-application --values ./helm/java-application/tests/values-test.yaml
scripts/16-helm/test-helm-release.sh --namespace demo --release java-api-server
```

## Troubleshooting

| Symptom | Likely cause | Check with |
|---|---|---|
| `image.repository is required` | the image was not given | add `--set image.repository=... --set image.tag=...` |
| pod `ImagePullBackOff` | image not loaded into Kind, or wrong registry | `diagnose-image-pull`, `load-image-into-kind` |
| pod never Ready | readiness probe fails | `check-java-readiness`, `get-java-logs` |
| login loop or HTTP 401 | issuer or audience mismatch | `check-oidc-issuer`, `diagnose-jwt` |
| replicas keep changing | HPA and KEDA both own the Deployment | `get-hpa`, `get-scaled-objects` |
