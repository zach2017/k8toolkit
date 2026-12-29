# 43-troubleshooting - Troubleshooting

Focused diagnostic scripts. Each one answers a single question - "why is
this pod not starting?", "why do I get a 503?" - by collecting evidence in a
fixed order and printing one report.

How to read a report:
  [PASS]  this was checked and is fine
  [FAIL]  this was checked and is wrong - a CONFIRMED finding
  [WARN]  this may be a problem, or is worth knowing
  [SKIP]  not checked, with the reason
  [UNKNOWN] could not be checked (no permission, component not reachable).
          Unknown is not the same as failed.
Under a finding you see the observed evidence, what it means (a POSSIBLE
cause - the script cannot read minds), and which scripts to run next.

Every diagnostic script is read-only. Nothing is restarted, deleted or
"fixed" automatically: you decide what to change once you understand the
cause. Log lines are not copied into these reports; use the log scripts,
which mask passwords and tokens.

Start broad when you do not know where the problem is (diagnose-cluster,
diagnose-namespace), then go narrow (diagnose-pod, diagnose-503 ...).

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `diagnose-cluster` | Diagnose the cluster as a whole - API server, nodes, system pods, DNS, scheduling and recent warnings. | No | `./diagnose-cluster.sh ` |
| `diagnose-node` | Diagnose one node - readiness, pressure conditions, scheduling state, taints and the pods on it. | No | `./diagnose-node.sh --node kind-demo-worker` |
| `diagnose-namespace` | Diagnose a namespace - which workloads are unhealthy, and the first evidence why. | No | `./diagnose-namespace.sh --namespace demo` |
| `diagnose-deployment` | Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar. | No | `./diagnose-deployment.sh --namespace demo --deployment java-api-server` |
| `diagnose-pod` | Diagnose one pod - scheduling, containers, exit codes, restarts, readiness and events. | No | `./diagnose-pod.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde` |
| `diagnose-service` | Diagnose one Service - selector, matching pods, ready endpoints, ports and policies in the way. | No | `./diagnose-service.sh --namespace demo --service java-api-server` |
| `diagnose-dns` | Diagnose name resolution in the cluster - CoreDNS, its Service, and a lookup from a test pod. | No | `./diagnose-dns.sh --namespace demo` |
| `diagnose-network` | Diagnose why one pod cannot reach a Service - name, endpoints, policies, mutual TLS - with a real request from a test pod. | No | `./diagnose-network.sh --namespace demo --service java-api-server --path /api/hello` |
| `diagnose-ingress` | Diagnose Kubernetes Ingress objects of a namespace - class, backends, address and TLS Secrets. | No | `./diagnose-ingress.sh --namespace demo` |
| `diagnose-loadbalancer` | Diagnose a Service of type LoadBalancer - external address, events and the pods behind it. | No | `./diagnose-loadbalancer.sh --namespace istio-ingress --service istio-ingressgateway` |
| `diagnose-image-pull` | Diagnose images that cannot be downloaded - which image, the registry's answer, and the pull credentials. | No | `./diagnose-image-pull.sh --namespace demo` |
| `diagnose-crashloop` | Diagnose containers that crash again and again - exit code, reason, restarts and what to read next. | No | `./diagnose-crashloop.sh --namespace demo` |
| `diagnose-oom` | Diagnose containers that were killed for using too much memory - who, when, and the limits in force. | No | `./diagnose-oom.sh --namespace demo` |
| `diagnose-pending-pod` | Diagnose pods that stay Pending - the scheduler's reason, unbound volumes, quotas, and the nodes' room. | No | `./diagnose-pending-pod.sh --namespace demo` |
| `diagnose-probe-failure` | Diagnose failing startup, readiness and liveness probes of a Deployment - configuration, events and port mismatches. | No | `./diagnose-probe-failure.sh --namespace demo --deployment java-api-server` |
| `diagnose-helm` | Diagnose a Helm release - status, last operation, and whether the objects it created are healthy. | No | `./diagnose-helm.sh --namespace demo --release java-api-server` |
| `diagnose-istio` | Diagnose the service mesh - control plane, injection, gateways, and whether the proxies have current configuration. | No | `./diagnose-istio.sh ` |
| `diagnose-sidecar` | Diagnose the Istio sidecar of one pod - injected or not and why, ready or not, in sync or not. | No | `./diagnose-sidecar.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde` |
| `diagnose-mtls` | Diagnose mutual TLS problems in a namespace - the mode in force, conflicting rules, and pods outside the mesh. | No | `./diagnose-mtls.sh --namespace demo` |
| `diagnose-certificate` | Diagnose a TLS Secret - readable, valid for a host, not expiring, chain complete - and cert-manager's state for it. | No | `./diagnose-certificate.sh --namespace istio-ingress --secret demo-tls --host shop.demo.local` |
| `diagnose-keycloak` | Diagnose Keycloak - pods, database, Secrets, health endpoints and its public address. | No | `./diagnose-keycloak.sh ` |
| `diagnose-oidc` | Diagnose the OpenID Connect set-up between Keycloak, the mesh and the applications - issuer, keys, policies and client secrets. | No | `./diagnose-oidc.sh ` |
| `diagnose-postgresql` | Diagnose PostgreSQL - pod, volume, Secret, readiness and restarts. | No | `./diagnose-postgresql.sh ` |
| `diagnose-java-startup` | Diagnose a Java (Spring Boot) Deployment that does not start - crashes, memory, probes, missing configuration and Secrets. | No | `./diagnose-java-startup.sh --namespace demo --deployment java-api-server` |
| `diagnose-keda` | Diagnose KEDA autoscaling in a namespace - KEDA's own health, failing triggers, fallbacks and competing autoscalers. | No | `./diagnose-keda.sh --namespace demo` |
| `diagnose-hpa` | Diagnose one HorizontalPodAutoscaler - can it read its metrics, may it scale, is it at a limit? | No | `./diagnose-hpa.sh --namespace demo --name grocery-api` |
| `diagnose-prometheus` | Diagnose monitoring - is Prometheus up, does it scrape, and what is it missing? | No | `./diagnose-prometheus.sh ` |
| `diagnose-jwt` | Diagnose a rejected access token - read its claims (without printing the token) and compare them with what the mesh accepts. | No | `./diagnose-jwt.sh --token-file ./secrets/access-token.txt` |
| `diagnose-sso` | Diagnose single sign-on end to end - Keycloak, its public address and certificate, the mesh's token rules and the login proxy. | No | `./diagnose-sso.sh ` |
| `diagnose-aks` | Diagnose an Azure AKS cluster from the Azure side - provisioning state, power state, node pools and available upgrades. | No | `./diagnose-aks.sh --resource-group rg-demo --cluster aks-demo` |
| `collect-support-bundle` | Collect the reports that someone helping you will ask for - cluster, namespace, errors, events - into one folder, with secrets masked. | No | `./collect-support-bundle.sh --namespace demo` |
| `diagnose-storage` | Diagnose storage problems of a namespace - claims, storage classes, provisioning events and pods that wait for volumes. | No | `./diagnose-storage.sh --namespace database` |
| `diagnose-pvc` | Diagnose PersistentVolumeClaims of a namespace that stay unbound or cannot be mounted - claims, storage classes, provisioning events and pods that wait for volumes. | No | `./diagnose-pvc.sh --namespace database` |
| `diagnose-istio-gateway` | Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets. | No | `./diagnose-istio-gateway.sh ` |
| `diagnose-ingress-gateway` | Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets. | No | `./diagnose-ingress-gateway.sh ` |
| `diagnose-401` | Diagnose an HTTP 401 (Unauthorized) answer - the caller did not prove who it is. | No | `./diagnose-401.sh --namespace demo` |
| `diagnose-403` | Diagnose an HTTP 403 (Forbidden) answer - the caller is known but not allowed. | No | `./diagnose-403.sh --namespace demo` |
| `diagnose-404` | Diagnose an HTTP 404 (Not Found) answer. | No | `./diagnose-404.sh --namespace demo` |
| `diagnose-502` | Diagnose an HTTP 502 (Bad Gateway) answer - the proxy reached the backend but got garbage or a broken connection. | No | `./diagnose-502.sh --namespace demo` |
| `diagnose-503` | Diagnose an HTTP 503 (Service Unavailable) answer - no healthy backend could be reached. | No | `./diagnose-503.sh --namespace demo` |
| `diagnose-504` | Diagnose an HTTP 504 (Gateway Timeout) answer - the backend did not answer in time. | No | `./diagnose-504.sh --namespace demo` |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/tasks/debug/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/>
- <https://istio.io/latest/docs/ops/common-problems/>
- <https://keda.sh/docs/latest/troubleshooting/>
