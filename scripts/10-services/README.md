# 10-services - Services

List, inspect, create, update, delete and port-forward Services, and look at
the endpoints that stand behind them. A Service gives a group of pods one
stable name and address.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-services` | List Services with type, addresses, ports and pod selector. | No | `./get-services.sh --namespace demo` |
| `get-service-status` | Check that a Service exists, selects pods and has ready endpoints. | No | `./get-service-status.sh --namespace demo --service grocery-api` |
| `describe-service` | Print the full kubectl description of one Service, including events. | No | `./describe-service.sh --namespace demo --service grocery-api` |
| `get-service-endpoints` | List the pod addresses behind Services and whether each one is ready. | No | `./get-service-endpoints.sh --namespace demo` |
| `get-endpoint-slices` | List EndpointSlices with their Service, address type, ports and endpoint count. | No | `./get-endpoint-slices.sh --namespace demo` |
| `get-service-selectors` | Show which pod labels Services select, or list the pods one Service selects. | No | `./get-service-selectors.sh --namespace demo` |
| `get-service-ports` | List the ports of Services (name, port, target port, node port, protocol). | No | `./get-service-ports.sh --namespace demo` |
| `get-service-external-ip` | List Services that are reachable from outside the cluster and their external addresses. | No | `./get-service-external-ip.sh --namespace demo` |
| `get-service-dns` | Show the DNS names under which a Service can be reached from inside the cluster. | No | `./get-service-dns.sh --namespace demo --service grocery-api` |
| `update-service` | Change the type, pod selector, labels or annotations of a Service. | Yes | `./update-service.sh --namespace demo --name grocery-api --label tier=backend --dry-run` |
| `delete-service` | Delete a Service after confirmation; the pods behind it keep running. | Yes (asks first) | `./delete-service.sh --namespace demo --service grocery-api` |
| `port-forward-service` | Open a temporary tunnel from a local port to a port of a Service. | No | `./port-forward-service.sh --namespace demo --service grocery-api --local-port 8080 --remote-port 8080` |
| `create-clusterip-service` | Create or update an internal (ClusterIP) Service for a set of pods. | Yes | `./create-clusterip-service.sh --namespace demo --name grocery-api --port 80 --target-port 8080` |
| `create-headless-service` | Create or update a headless Service for a set of pods. | Yes | `./create-headless-service.sh --namespace demo --name grocery-api --port 80 --target-port 8080` |
| `create-nodeport-service` | Create or update a NodePort Service for a set of pods. | Yes | `./create-nodeport-service.sh --namespace demo --name grocery-api --port 80 --target-port 8080` |
| `create-loadbalancer-service` | Create or update a LoadBalancer Service for a set of pods. | Yes | `./create-loadbalancer-service.sh --namespace demo --name grocery-api --port 80 --target-port 8080` |

More: [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/services-networking/service/>
- <https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/>
- <https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/>
