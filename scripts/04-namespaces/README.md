# 04-namespaces - Namespace Management

Create, inspect, label and delete namespaces, set quotas, and control Istio
sidecar injection. System namespaces listed in PROTECTED_NAMESPACES are never
deleted by this toolkit. Scripts that change or delete a namespace require
--namespace on the command line; a profile default is not accepted for them.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `list-namespaces` | List namespaces with status, Istio injection label, Pod Security level and age. | No | `./list-namespaces.sh ` |
| `get-current-namespace` | Print the namespace that toolkit scripts will use when you do not pass --namespace. | No | `./get-current-namespace.sh --namespace demo` |
| `create-namespace` | Create a namespace, optionally with Istio injection and a Pod Security level. | Yes | `./create-namespace.sh --namespace demo --istio-injection --pod-security restricted` |
| `delete-namespace` | Delete a namespace and everything in it, after an explicit confirmation. | Yes (asks first) | `./delete-namespace.sh --namespace demo --dry-run` |
| `switch-namespace` | Change the default namespace of a kubeconfig context. | No | `./switch-namespace.sh --namespace demo` |
| `describe-namespace` | Print the kubectl description of a namespace, including quotas and limit ranges. | No | `./describe-namespace.sh --namespace demo` |
| `get-namespace-status` | Summarise one namespace (phase, labels, workloads, pods by state and warnings). | No | `./get-namespace-status.sh --namespace demo` |
| `get-namespace-resources` | List the workloads, services, configuration and storage objects in a namespace. | No | `./get-namespace-resources.sh --namespace demo` |
| `get-namespace-events` | List the events of one namespace, oldest first. | No | `./get-namespace-events.sh --namespace demo` |
| `get-namespace-errors` | Show the warning events and failing containers of one namespace. | No | `./get-namespace-errors.sh --namespace demo` |
| `get-namespace-usage` | Show current CPU and memory use of the pods in a namespace. | No | `./get-namespace-usage.sh --namespace demo` |
| `label-namespace` | Add or change labels on a namespace. | Yes | `./label-namespace.sh --namespace demo --label team=grocery --label env=demo` |
| `remove-namespace-label` | Remove a label from a namespace. | Yes | `./remove-namespace-label.sh --namespace demo --key team` |
| `set-namespace-quota` | Create or update a ResourceQuota that caps what a namespace may use. | Yes | `./set-namespace-quota.sh --namespace demo --pods 20 --requests-cpu 4 --requests-memory 8Gi` |
| `get-namespace-quota` | Show the ResourceQuotas of a namespace with limits and current use. | No | `./get-namespace-quota.sh --namespace demo` |
| `set-namespace-limit-range` | Create or update a LimitRange that gives containers default CPU and memory requests and limits. | Yes | `./set-namespace-limit-range.sh --namespace demo` |
| `enable-istio-injection` | Label a namespace so that new pods get an Istio sidecar. | Yes | `./enable-istio-injection.sh --namespace demo` |
| `disable-istio-injection` | Remove the Istio injection labels from a namespace. | Yes | `./disable-istio-injection.sh --namespace demo` |
| `check-istio-injection` | Check whether a namespace is labelled for Istio injection and which pods really have a sidecar. | No | `./check-istio-injection.sh --namespace demo` |

More: [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/>
- <https://kubernetes.io/docs/concepts/policy/resource-quotas/>
- <https://kubernetes.io/docs/concepts/security/pod-security-admission/>
