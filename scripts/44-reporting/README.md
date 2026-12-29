# 44-reporting - Reports

One-page reports about a cluster, a namespace or a part of the platform -
for a hand-over, a review, or the record before and after a change.

Every report can be written as Markdown (the default here), a standalone
HTML page that works offline, plain text, JSON, YAML or CSV. Add
--output-file to save it; progress messages go to the error stream, so the
file holds the report only.

Reports are read-only and never contain Secret values, tokens or raw log
lines. "(unavailable ...)" in a report means the information could not be
read (no permission, component not installed) - that is different from
zero, and the reports keep the two apart.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `generate-cluster-health-report` | Write a health report of the whole cluster - nodes, system components, workloads and warnings. | No | `./generate-cluster-health-report.sh --output-file ./reports/cluster-health.md` |
| `generate-namespace-report` | Write a report of one namespace - workloads, Services, storage, autoscaling, configuration objects and current problems. | No | `./generate-namespace-report.sh --namespace demo --output-file ./reports/namespace-demo.md` |
| `generate-deployment-report` | Write a report of one Deployment - specification summary, rollout, pods, Service, autoscaler and events. | No | `./generate-deployment-report.sh --namespace demo --deployment java-api-server --output-file ./reports/java-api-server.md` |
| `generate-pod-report` | Write a report of one pod - containers, images, state, restarts, resources, conditions and events. | No | `./generate-pod-report.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde --output-file ./reports/pod.md` |
| `generate-network-report` | Write a report of a namespace's network set-up - Services, endpoints, policies, mesh routes and gateways. | No | `./generate-network-report.sh --namespace demo --output-file ./reports/network-demo.md` |
| `generate-storage-report` | Write a report of a namespace's storage - claims, volumes, classes and which pods use them. | No | `./generate-storage-report.sh --namespace database --output-file ./reports/storage-database.md` |
| `generate-istio-report` | Write a report of the service mesh - control plane, gateways, injected namespaces, routes and security policies. | No | `./generate-istio-report.sh --output-file ./reports/istio.md` |
| `generate-keycloak-report` | Write a report of Keycloak - installation, database, public address, realm objects and client secrets (names only). | No | `./generate-keycloak-report.sh --output-file ./reports/keycloak.md` |
| `generate-keda-report` | Write a report of KEDA - installation, every ScaledObject with its triggers and state, and current problems. | No | `./generate-keda-report.sh --output-file ./reports/keda.md` |
| `generate-troubleshooting-report` | Write a troubleshooting report of a namespace - every current problem with its evidence, in one document. | No | `./generate-troubleshooting-report.sh --namespace demo --output-file ./reports/troubleshooting-demo.md` |
| `generate-full-platform-report` | Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA. | No | `./generate-full-platform-report.sh --namespace demo` |

More: [docs/10-Script-Reference.md](../../docs/10-Script-Reference.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/reference/kubectl/quick-reference/>
- <https://prometheus.io/docs/prometheus/latest/querying/basics/>
