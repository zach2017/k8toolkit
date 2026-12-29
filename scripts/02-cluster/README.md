# 02-cluster - Cluster Management

Read-only views of the whole cluster: health, version, capacity, events and
the control plane. On managed platforms such as AKS the provider runs etcd,
the scheduler and the controller manager; checks that cannot see them report
UNKNOWN or "managed" - never FAIL.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-cluster-status` | Show a one-screen summary of the cluster (version, nodes, workloads, pods and warnings). | No | `./get-cluster-status.sh --context kind-demo-cluster` |
| `get-cluster-info` | Show the addresses of the control plane and core services. | No | `./get-cluster-info.sh ` |
| `get-cluster-version` | Show the kubectl client version and the cluster (server) version. | No | `./get-cluster-version.sh ` |
| `get-cluster-health` | Check the health endpoints of the API server, the nodes and the core add-ons. | No | `./get-cluster-health.sh ` |
| `get-cluster-capacity` | List CPU, memory and pod capacity of every node, and what is left for workloads. | No | `./get-cluster-capacity.sh ` |
| `get-cluster-usage` | Show current CPU and memory use of every node. | No | `./get-cluster-usage.sh ` |
| `get-cluster-endpoints` | Show the API server address and the endpoints behind the built-in kubernetes Service. | No | `./get-cluster-endpoints.sh ` |
| `get-cluster-events` | List recent events from every namespace, oldest first. | No | `./get-cluster-events.sh --type Warning` |
| `get-cluster-errors` | List Warning events and containers in an error state across the whole cluster. | No | `./get-cluster-errors.sh ` |
| `get-cluster-warnings` | List Warning events from every namespace, oldest first. | No | `./get-cluster-warnings.sh ` |
| `get-cluster-resources` | Count the main kinds of resources in the cluster. | No | `./get-cluster-resources.sh ` |
| `get-cluster-api-resources` | List every resource type the cluster serves (built-in and custom). | No | `./get-cluster-api-resources.sh ` |
| `get-cluster-api-versions` | List the API groups and versions the cluster serves. | No | `./get-cluster-api-versions.sh ` |
| `get-cluster-crds` | List the CustomResourceDefinitions installed in the cluster. | No | `./get-cluster-crds.sh ` |
| `get-cluster-addons` | List the system add-ons running in kube-system and say which platform components are present. | No | `./get-cluster-addons.sh ` |
| `get-cluster-dns-status` | Check the cluster DNS deployment, its Service and its endpoints. | No | `./get-cluster-dns-status.sh ` |
| `get-cluster-metrics` | Show whether the metrics API works and the current use of nodes. | No | `./get-cluster-metrics.sh ` |
| `get-cluster-resource-quotas` | List ResourceQuotas in every namespace with their limits and current use. | No | `./get-cluster-resource-quotas.sh ` |
| `get-cluster-limit-ranges` | List LimitRanges in every namespace (default requests and limits for containers). | No | `./get-cluster-limit-ranges.sh ` |
| `get-cluster-pod-capacity` | Show how many pods each node can hold. | No | `./get-cluster-pod-capacity.sh ` |
| `get-cluster-network-info` | Show what can be read about the cluster network (DNS, pod ranges, network plugin). | No | `./get-cluster-network-info.sh ` |
| `get-cluster-storage-info` | Show storage classes, CSI drivers and the state of persistent volumes. | No | `./get-cluster-storage-info.sh ` |
| `get-cluster-security-summary` | Summarise cluster-wide security settings that can be read through the API. | No | `./get-cluster-security-summary.sh ` |
| `get-cluster-inventory` | List every workload controller in the cluster with replicas and images. | No | `./get-cluster-inventory.sh --output csv --output-file ./reports/inventory.csv` |
| `get-control-plane-status` | Show what can be seen of the control plane and say clearly when the platform manages it. | No | `./get-control-plane-status.sh ` |
| `check-api-server` | Check that the Kubernetes API server is reachable, ready and answering requests. | No | `./check-api-server.sh ` |
| `check-scheduler` | Check that a scheduler is active by looking at its leader lease and at unscheduled pods. | No | `./check-scheduler.sh ` |
| `check-controller-manager` | Check that the controller manager is active by looking at its leader lease. | No | `./check-controller-manager.sh ` |
| `check-etcd-status` | Check etcd health through the API server, and directly only where the platform allows it. | No | `./check-etcd-status.sh ` |
| `check-core-dns` | Check that CoreDNS is running and that its Service has endpoints. | No | `./check-core-dns.sh ` |
| `check-metrics-server` | Check that the resource metrics API (Metrics Server) is installed and answering. | No | `./check-metrics-server.sh ` |
| `check-cluster-connectivity` | Check the network path from this computer to the API server, step by step. | No | `./check-cluster-connectivity.sh ` |
| `check-cluster-permissions` | Check which cluster-wide reads your account may perform. | No | `./check-cluster-permissions.sh ` |
| `watch-cluster-health` | Refresh a list of nodes and of pods that are not healthy until Ctrl+C or the time limit. | No | `./watch-cluster-health.sh --interval 5 --timeout 10m` |
| `generate-cluster-report` | Write a full cluster health report (version, nodes, workloads, storage, events and platform components). | No | `./generate-cluster-report.sh --output html --output-file ./reports/cluster.html` |

More: [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/overview/components/>
- <https://kubernetes.io/docs/tasks/debug/debug-cluster/>
- <https://kubernetes.io/docs/reference/using-api/health-checks/>
