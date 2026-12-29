# 21-istio-routing - Istio gateway and traffic management

One shared Istio ingress gateway serves every application of the platform;
each application gets its own route (VirtualService):

  Shared Istio Gateway
      +-- home.demo.local      Public home page
      +-- keycloak.demo.local  Keycloak
      +-- app.demo.local       Java web application
      +-- api.demo.local       Java API
      +-- admin.demo.local     Java administration application
      +-- grafana.demo.local, kiali.demo.local   Monitoring

Host-based routing (one host name per application) is the main model here,
because it keeps sign-in simple: redirect URIs, cookies and the Keycloak
issuer all belong to exactly one host. Path-based routing (/app, /api,
/admin, /auth on one host) is supported by create-path-route, but then
every application must know its path prefix (context path), cookies are
shared by all applications on the host, and Keycloak needs its relative
path set. See docs/16-Istio-Routing.md before choosing it.

Two routing APIs exist: Istio's own (Gateway, VirtualService) and the
Kubernetes Gateway API (Gateway, HTTPRoute). Use ONE of them for a host.
The scripts refuse to create a route for a host that the other API already
serves, and check-route-conflicts finds existing overlaps.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `install-gateway-config` | Install the shared Gateway (hosts, HTTPS with the TLS Secret, HTTP to HTTPS redirect) with the toolkit's Helm chart. | Yes | `./install-gateway-config.sh --dry-run` |
| `uninstall-gateway-config` | Remove the shared Gateway release (the gateway pods and the TLS Secret are kept). | Yes (asks first) | `./uninstall-gateway-config.sh --dry-run` |
| `install-istio-routing` | Install the routes of the demonstration applications (one VirtualService per host) with the toolkit's Helm chart. | Yes | `./install-istio-routing.sh --dry-run` |
| `uninstall-istio-routing` | Remove the route release of the demonstration applications. | Yes (asks first) | `./uninstall-istio-routing.sh --dry-run` |
| `create-istio-gateway` | Create or update an Istio Gateway - the listener configuration of the ingress gateway for a set of hosts. | Yes | `./create-istio-gateway.sh --name shop-gateway --host shop.demo.local --credential-name demo-tls --dry-run` |
| `get-istio-gateways` | List Istio Gateways with pod selector, listeners, hosts and TLS Secret. | No | `./get-istio-gateways.sh --all-namespaces` |
| `describe-istio-gateway` | Show one Istio Gateway in full - every listener, host and TLS setting. | No | `./describe-istio-gateway.sh --name demo-gateway` |
| `delete-istio-gateway` | Delete an Istio Gateway (the gateway pods keep running but stop serving its hosts). | Yes (asks first) | `./delete-istio-gateway.sh --name shop-gateway --dry-run` |
| `get-virtual-services` | List VirtualServices with hosts, gateways, destinations (with weights) and timeouts. | No | `./get-virtual-services.sh --namespace demo` |
| `describe-virtual-service` | Show one VirtualService in full - matches, rewrites, destinations, weights, timeouts and retries. | No | `./describe-virtual-service.sh --namespace demo --name java-api-server` |
| `delete-virtual-service` | Delete a VirtualService (requests for its hosts then get HTTP 404 at the gateway). | Yes (asks first) | `./delete-virtual-service.sh --namespace demo --name shop-route --dry-run` |
| `create-destination-rule` | Create or update a DestinationRule - how to talk to a Service (TLS mode) and which versions (subsets) it has. | Yes | `./create-destination-rule.sh --namespace demo --name java-api-server --host java-api-server --subset v1=v1 --subset v2=v2 --dry-run` |
| `get-destination-rules` | List DestinationRules with host, TLS mode, subsets and traffic policies. | No | `./get-destination-rules.sh --namespace demo` |
| `delete-destination-rule` | Delete a DestinationRule (routes that use its subsets then fail). | Yes (asks first) | `./delete-destination-rule.sh --namespace demo --name java-api-server --dry-run` |
| `create-service-entry` | Create or update a ServiceEntry so that the mesh knows a destination outside the cluster. | Yes | `./create-service-entry.sh --namespace demo --name login-microsoft --host login.microsoftonline.com --dry-run` |
| `get-service-entries` | List ServiceEntries with hosts, ports, location and resolution. | No | `./get-service-entries.sh --namespace demo` |
| `create-traffic-split` | Create or update a route that divides traffic for a host between two Services by weight. | Yes | `./create-traffic-split.sh --namespace demo --name shop-split --host shop.demo.local --service-a shop-v1 --service-b shop-v2 --weight-a 90 --dry-run` |
| `configure-request-timeout` | Set the request timeout of a route (how long the proxy waits for the backend before answering 504). | Yes | `./configure-request-timeout.sh --namespace demo --name java-api-server --request-timeout 10s --dry-run` |
| `configure-retries` | Set the retry policy of a route (how often and when the proxy tries a failed request again). | Yes | `./configure-retries.sh --namespace demo --name java-api-server --retry-attempts 3 --per-try-timeout 2s --dry-run` |
| `check-gateway-listeners` | Check that the ingress gateway can serve its Gateways - pods ready, ports exposed, TLS Secrets present. | No | `./check-gateway-listeners.sh ` |
| `check-gateway-routes` | Check that every VirtualService points to a gateway that exists and that serves the route's hosts. | No | `./check-gateway-routes.sh --all-namespaces` |
| `check-gateway-backends` | Check that every route destination is a Service that exists and has ready endpoints. | No | `./check-gateway-backends.sh --all-namespaces` |
| `check-route-conflicts` | Find competing routing configuration - hosts claimed by several VirtualServices, or served by both routing APIs. | No | `./check-route-conflicts.sh ` |
| `test-gateway-route` | Send one HTTPS request through the ingress gateway for a host and path, and report the answer. | No | `./test-gateway-route.sh --host app.demo.local --address 127.0.0.1 --port 8443 --cacert ./certificates/ca.crt` |
| `configure-demo-hosts` | Show the hosts-file lines that make the demonstration host names point to the ingress gateway (nothing is changed). | No | `./configure-demo-hosts.sh ` |
| `create-gateway-api-route` | Optional Kubernetes Gateway API: create or update an HTTPRoute that sends a host (and path) to a Service. | Yes | `./create-gateway-api-route.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --dry-run` |
| `create-virtual-service` | Create or update a VirtualService: send requests for a host (and optionally a path) to a Service. | Yes | `./create-virtual-service.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --dry-run` |
| `create-host-route` | Create or update a host-based route: everything for one host name goes to one Service. | Yes | `./create-host-route.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --dry-run` |
| `create-path-route` | Create or update a path-based route: one path prefix of a shared host goes to a Service. | Yes | `./create-path-route.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --path-prefix /api --dry-run` |
| `create-https-route` | Create or update a public HTTPS route: a host on the shared gateway, TLS ending at the gateway. | Yes | `./create-https-route.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --dry-run` |
| `create-http-route` | Create or update an in-mesh HTTP route: requests between workloads for a Service host (no gateway). | Yes | `./create-http-route.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --dry-run` |
| `create-canary-route` | Create or update a canary release: a small share of requests goes to the new version of a Service. | Yes | `./create-canary-route.sh --namespace demo --name java-api-server --host api.demo.local --service java-api-server --stable-version v1 --canary-version v2 --dry-run` |
| `create-blue-green-route` | Create or update a blue-green switch: all requests go to ONE of two complete versions of a Service. | Yes | `./create-blue-green-route.sh --namespace demo --name java-api-server --host api.demo.local --service java-api-server --blue-version v1 --green-version v2 --dry-run` |
| `configure-connection-pool` | Set connection limits for calls to a Service (in the DestinationRule of that Service). | Yes | `./configure-connection-pool.sh --namespace demo --name java-api-server --dry-run` |
| `configure-outlier-detection` | Set outlier detection: stop sending requests to pods that keep failing (in the DestinationRule of that Service). | Yes | `./configure-outlier-detection.sh --namespace demo --name java-api-server --dry-run` |
| `configure-circuit-breaker` | Set a circuit breaker: small connection limits plus removal of failing pods (in the DestinationRule of that Service). | Yes | `./configure-circuit-breaker.sh --namespace demo --name java-api-server --dry-run` |

More: [docs/16-Istio-Routing.md](../../docs/16-Istio-Routing.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://istio.io/latest/docs/concepts/traffic-management/>
- <https://istio.io/latest/docs/reference/config/networking/virtual-service/>
- <https://istio.io/latest/docs/reference/config/networking/destination-rule/>
- <https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/>
