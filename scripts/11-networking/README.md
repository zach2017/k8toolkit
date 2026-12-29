# 11-networking - Networking and Connectivity

Inspect Ingress, Gateway API and NetworkPolicy objects, test connectivity
(DNS, TCP, HTTP, HTTPS) from inside the cluster or from this computer, and
create small diagnostic pods to test from. In-cluster tests run inside a
toolkit test pod (create it with deploy-curl-test-pod), never inside your
application pods.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-ingress` | List Ingress objects with class, hosts, address and TLS secrets. | No | `./get-ingress.sh --namespace demo` |
| `describe-ingress` | Print the full kubectl description of one Ingress, including backends and events. | No | `./describe-ingress.sh --namespace demo --name demo-ingress` |
| `get-ingress-classes` | List IngressClasses and which one is the default. | No | `./get-ingress-classes.sh ` |
| `get-gateway-classes` | List Gateway API GatewayClasses and whether their controller accepted them. | No | `./get-gateway-classes.sh ` |
| `get-gateways` | List Gateway API Gateways with class, addresses, listeners and status. | No | `./get-gateways.sh --namespace demo` |
| `get-http-routes` | List Gateway API HTTPRoutes with hostnames, parent gateways and backends. | No | `./get-http-routes.sh --namespace demo` |
| `get-network-policies` | List NetworkPolicies with the pods they select and how many rules they have. | No | `./get-network-policies.sh --namespace demo` |
| `create-network-policy` | Create or update a NetworkPolicy from a well-known pattern (default deny, allow from a namespace, allow DNS ...). | Yes | `./create-network-policy.sh --namespace demo --name default-deny --type default-deny-ingress --dry-run` |
| `apply-network-policy` | Apply a NetworkPolicy manifest file, with a server-side dry run on request. | Yes | `./apply-network-policy.sh --namespace demo --file ./manifests/network-policies/default-deny.yaml --dry-run` |
| `delete-network-policy` | Delete a NetworkPolicy after confirmation. | Yes (asks first) | `./delete-network-policy.sh --namespace demo --name default-deny --dry-run` |
| `check-network-policy` | Check which NetworkPolicies exist in a namespace, whether a default-deny is in place and which policies select one pod. | No | `./check-network-policy.sh --namespace demo` |
| `get-network-summary` | Summarise the networking objects of a namespace or of the whole cluster. | No | `./get-network-summary.sh --namespace demo` |
| `check-service-connectivity` | Test from inside the cluster that a Service name resolves, its port accepts connections and it answers HTTP. | No | `./check-service-connectivity.sh --namespace demo --service grocery-api` |
| `check-pod-connectivity` | Test from one pod whether a TCP port of another pod (or of an IP address) accepts connections. | No | `./check-pod-connectivity.sh --namespace demo --to-pod grocery-api-7d9f8b6c5-x2x4q --port 8080` |
| `check-dns-resolution` | Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name). | No | `./check-dns-resolution.sh --namespace demo --service grocery-api` |
| `check-http-endpoint` | Request an HTTP or HTTPS URL, from this computer or from a test pod, and compare the status code with what you expect. | No | `./check-http-endpoint.sh --url https://api.demo.local/api/hello --expect-status 401` |
| `check-https-endpoint` | Check that an HTTPS URL completes a TLS handshake with a trusted certificate and answers. | No | `./check-https-endpoint.sh --url https://keycloak.demo.local/realms/demorealm/.well-known/openid-configuration --cacert ./certificates/ca.crt` |
| `check-tcp-port` | Check whether a TCP port accepts connections, from this computer or from a test pod. | No | `./check-tcp-port.sh --host keycloak.demo.local --port 443` |
| `check-service-routing` | Follow the chain Service -> selector -> endpoints -> pod ports and show where it breaks. | No | `./check-service-routing.sh --namespace demo --service grocery-api` |
| `check-loadbalancer-status` | Check that LoadBalancer Services received an external address and show related events. | No | `./check-loadbalancer-status.sh --all-namespaces` |
| `deploy-java-test-client` | Start the Java service client as a temporary test pod that calls an API from inside the cluster. | Yes | `./deploy-java-test-client.sh --namespace demo --image registry.example.com/java-service-client --tag 1.0.0 --dry-run` |
| `delete-test-pod` | Delete the toolkit's diagnostic test pods (one by name, or all of them in the namespace). | Yes (asks first) | `./delete-test-pod.sh --namespace demo --dry-run` |
| `deploy-curl-test-pod` | Start a small temporary pod with curl, nc and nslookup to test from inside the cluster. | Yes | `./deploy-curl-test-pod.sh --namespace demo` |
| `deploy-dns-test-pod` | Start a small temporary pod with nslookup, wget and nc (BusyBox) to test from inside the cluster. | Yes | `./deploy-dns-test-pod.sh --namespace demo` |
| `deploy-network-test-pod` | Start a small temporary pod with dig, curl, nc, traceroute, openssl and many more (netshoot) to test from inside the cluster. | Yes | `./deploy-network-test-pod.sh --namespace demo` |
| `deploy-mesh-test-pod` | Start a small temporary pod with curl plus an Istio sidecar to test from inside the cluster. | Yes | `./deploy-mesh-test-pod.sh --namespace demo` |
| `deploy-nonmesh-test-pod` | Start a small temporary pod with curl WITHOUT an Istio sidecar to test from inside the cluster. | Yes | `./deploy-nonmesh-test-pod.sh --namespace demo` |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/services-networking/>
- <https://kubernetes.io/docs/concepts/services-networking/network-policies/>
- <https://gateway-api.sigs.k8s.io/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/>
