# 05-nodes - Node Management

Inspect nodes and prepare them for maintenance. Cordon stops new pods from
landing on a node. Drain moves the existing pods away, respecting
PodDisruptionBudgets. On AKS, prefer node pool operations (upgrade, scale)
over changing individual nodes: the platform may replace nodes at any time.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-nodes` | List nodes with status, roles, version, address, CPU and memory. | No | `./get-nodes.sh ` |
| `get-node-details` | Show identity, system software, capacity and addresses of one node. | No | `./get-node-details.sh --node worker-1` |
| `describe-node` | Print the full kubectl description of one node (conditions, capacity, pods and events). | No | `./describe-node.sh --node worker-1` |
| `get-node-status` | Show whether nodes are Ready and schedulable, with their conditions. | No | `./get-node-status.sh ` |
| `get-node-capacity` | Show the capacity of nodes and how much of it pods may use. | No | `./get-node-capacity.sh ` |
| `get-node-usage` | Show current CPU and memory use of nodes. | No | `./get-node-usage.sh ` |
| `get-node-cpu` | List nodes sorted by current CPU use, highest first. | No | `./get-node-cpu.sh ` |
| `get-node-memory` | List nodes sorted by current memory use, highest first. | No | `./get-node-memory.sh ` |
| `get-node-pods` | List the pods that run on one node. | No | `./get-node-pods.sh --node worker-1` |
| `get-node-events` | List the events recorded for one node. | No | `./get-node-events.sh --node worker-1` |
| `get-node-errors` | Show unhealthy conditions and warning events of one node. | No | `./get-node-errors.sh --node worker-1` |
| `get-node-labels` | List the labels of one node. | No | `./get-node-labels.sh --node worker-1` |
| `get-node-taints` | List the taints of nodes (marks that keep ordinary pods away). | No | `./get-node-taints.sh ` |
| `get-node-conditions` | Show every condition of one node with reason, message and last change. | No | `./get-node-conditions.sh --node worker-1` |
| `get-node-pressure` | Show whether nodes are short of memory, disk space or process IDs. | No | `./get-node-pressure.sh ` |
| `get-node-versions` | List the kubelet, container runtime, kernel and operating system versions of every node. | No | `./get-node-versions.sh ` |
| `get-not-ready-nodes` | List nodes that are not Ready or are cordoned. | No | `./get-not-ready-nodes.sh ` |
| `check-node-network` | Check the network-related state of one node (addresses, pod range, NetworkUnavailable condition). | No | `./check-node-network.sh --node worker-1` |
| `check-node-storage` | Check the disk state of one node (DiskPressure condition and ephemeral storage). | No | `./check-node-storage.sh --node worker-1` |
| `label-node` | Add or change labels on a node. | Yes | `./label-node.sh --node worker-1 --label tier=backend` |
| `remove-node-label` | Remove a label from a node. | Yes | `./remove-node-label.sh --node worker-1 --key environment` |
| `taint-node` | Add a taint to a node so that only pods that tolerate it are scheduled there. | Yes | `./taint-node.sh --node worker-1 --key environment` |
| `remove-node-taint` | Remove a taint from a node. | Yes | `./remove-node-taint.sh --node worker-1 --key environment` |
| `cordon-node` | Mark a node unschedulable so that no new pods are placed on it. | Yes | `./cordon-node.sh --node worker-1` |
| `uncordon-node` | Mark a node schedulable again after maintenance. | Yes | `./uncordon-node.sh --node worker-1` |
| `drain-node` | Safely move pods off a node for maintenance, respecting PodDisruptionBudgets. | Yes (asks first) | `./drain-node.sh --node worker-1 --dry-run` |
| `watch-nodes` | Refresh the node list every few seconds until Ctrl+C or the time limit. | No | `./watch-nodes.sh --interval 5 --timeout 10m` |

More: [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/architecture/nodes/>
- <https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/>
- <https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/>
