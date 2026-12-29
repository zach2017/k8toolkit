# 08-logs - Logs

Read, search, filter, follow and export container logs. Every log script
accepts the same options (--since, --since-time, --tail, --previous,
--timestamps, --container, --all-containers, --search, --exclude,
--severity, --max-pods). Values that look like passwords or tokens are
replaced with *** unless --no-mask is given. All scripts are read-only.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-pod-logs` | Print the logs of one pod. | No | `./get-pod-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-container-logs` | Print the logs of one named container of a pod. | No | `./get-container-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --container api --tail 200` |
| `get-previous-logs` | Print the logs of the previous run of a container, from before it last restarted. | No | `./get-previous-logs.sh --namespace demo --pod crash` |
| `get-deployment-logs` | Print the logs of every pod of a Deployment, each line prefixed with its pod. | No | `./get-deployment-logs.sh --namespace demo --name grocery-api --since 15m` |
| `get-namespace-logs` | Print recent logs of every pod in a namespace, each line prefixed with its pod. | No | `./get-namespace-logs.sh --namespace demo --since 10m` |
| `get-service-logs` | Print the logs of the pods behind a Service. | No | `./get-service-logs.sh --namespace demo --service grocery-api --since 15m` |
| `get-job-logs` | Print the logs of the pods that a Job started. | No | `./get-job-logs.sh --namespace demo --job tk-load-test` |
| `get-init-container-logs` | Print the logs of the init containers of a pod. | No | `./get-init-container-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-istio-proxy-logs` | Print the logs of the Istio sidecar (istio-proxy) of a pod. | No | `./get-istio-proxy-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-keycloak-logs` | Print the logs of the Keycloak pods. | No | `./get-keycloak-logs.sh --since 15m` |
| `get-postgres-logs` | Print the logs of the PostgreSQL pods. | No | `./get-postgres-logs.sh --since 15m` |
| `get-keda-logs` | Print the logs of the KEDA operator, metrics server or admission webhooks. | No | `./get-keda-logs.sh --since 15m` |
| `get-ingress-logs` | Print the logs of the Istio ingress gateway pods. | No | `./get-ingress-logs.sh --since 15m` |
| `get-java-logs` | Print the logs of one of the Java demonstration applications. | No | `./get-java-logs.sh --namespace demo --app java-api-server --since 15m` |
| `search-logs` | Search the logs of a pod, of pods matching a label selector, or of a whole namespace. | No | `./search-logs.sh --namespace demo --search Exception --since 1h` |
| `filter-logs` | Filter cluster logs or a saved log file by text, excluded text and log level. | No | `./filter-logs.sh --namespace demo --severity ERROR --exclude health --since 30m` |
| `follow-logs` | Stream new log lines of a pod or of pods matching a selector until Ctrl+C or the time limit. | No | `./follow-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `export-logs` | Save the logs of pods to files, one file per pod, for an incident record or a support case. | No | `./export-logs.sh --namespace demo` |
| `get-prometheus-logs` | Print the logs of Prometheus. | No | `./get-prometheus-logs.sh --since 15m` |
| `get-grafana-logs` | Print the logs of Grafana. | No | `./get-grafana-logs.sh --since 15m` |
| `get-kiali-logs` | Print the logs of Kiali. | No | `./get-kiali-logs.sh --since 15m` |
| `get-jaeger-logs` | Print the logs of Jaeger. | No | `./get-jaeger-logs.sh --since 15m` |
| `get-cert-manager-logs` | Print the logs of cert-manager (controller, webhook and cainjector). | No | `./get-cert-manager-logs.sh --since 15m` |
| `get-opentelemetry-logs` | Print the logs of the OpenTelemetry Operator. | No | `./get-opentelemetry-logs.sh --since 15m` |
| `get-rabbitmq-logs` | Print the logs of the demonstration RabbitMQ. | No | `./get-rabbitmq-logs.sh --since 15m` |
| `get-redis-logs` | Print the logs of the demonstration Redis. | No | `./get-redis-logs.sh --since 15m` |
| `get-external-secrets-logs` | Print the logs of the External Secrets Operator. | No | `./get-external-secrets-logs.sh --since 15m` |
| `get-keyvault-csi-provider-logs` | Print the logs of the Azure Key Vault CSI provider. | No | `./get-keyvault-csi-provider-logs.sh --since 15m` |
| `get-keda-http-addon-logs` | Print the logs of the KEDA HTTP add-on. | No | `./get-keda-http-addon-logs.sh --since 15m` |
| `get-strimzi-logs` | Print the logs of the Strimzi operator. | No | `./get-strimzi-logs.sh --since 15m` |
| `get-loki-logs` | Print the logs of Loki. | No | `./get-loki-logs.sh --since 15m` |
| `get-tempo-logs` | Print the logs of Tempo. | No | `./get-tempo-logs.sh --since 15m` |
| `get-argocd-logs` | Print the logs of Argo CD. | No | `./get-argocd-logs.sh --since 15m` |
| `get-jenkins-logs` | Print the logs of Jenkins. | No | `./get-jenkins-logs.sh --since 15m` |
| `get-opensearch-logs` | Print the logs of OpenSearch. | No | `./get-opensearch-logs.sh --since 15m` |
| `get-openldap-logs` | Print the logs of OpenLDAP. | No | `./get-openldap-logs.sh --since 15m` |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/cluster-administration/logging/>
- <https://kubernetes.io/docs/reference/kubectl/generated/kubectl_logs/>
