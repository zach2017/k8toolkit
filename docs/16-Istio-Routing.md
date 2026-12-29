# Istio Routing

> Bring requests from outside to the right application: Gateway, hosts, paths, and safe ways to shift traffic.

This guide has 18 parts, always in the same order. New to the topic? Read parts 1 to 6. In a hurry? Go to part 10.

| | | |
|---|---|---|
| [1. What it is](#1-what-it-is) | [2. Why it matters](#2-why-it-matters) | [3. How it works](#3-how-it-works) |
| [4. Grocery store analogy](#4-grocery-store-analogy) | [5. School analogy](#5-school-analogy) | [6. Architecture diagram](#6-architecture-diagram) |
| [7. Prerequisites](#7-prerequisites) | [8. Installation steps](#8-installation-steps) | [9. Configuration](#9-configuration) |
| [10. Commands](#10-commands) | [11. Explanation of every command](#11-explanation-of-every-command) | [12. Expected output](#12-expected-output) |
| [13. Verification](#13-verification) | [14. Common mistakes](#14-common-mistakes) | [15. Troubleshooting](#15-troubleshooting) |
| [16. Security considerations](#16-security-considerations) | [17. Cleanup](#17-cleanup) | [18. Official links](#18-official-links) |

## 1. What it is

Routing decides where a request goes. A **Gateway** object says which host names and ports the entrance accepts. A **VirtualService** says: this host and path go to that Service. A **DestinationRule** says how to talk to that Service.

## 2. Why it matters

With routing rules you can publish several applications behind one entrance, send a small share of traffic to a new version, add timeouts and retries, and stop calling a pod that keeps failing.

## 3. How it works

The demonstration publishes five hosts through one gateway: the public home page, the web client, the API, the administration and Keycloak. The charts `istio-gateway-config` and `istio-routing` hold those rules.

On a laptop the host names do not exist in DNS. `configure-demo-hosts` shows the lines for your hosts file - and writes them only when you say so.

## 4. Grocery store analogy

Routing rules are like the signs above the aisles: they decide which department a customer is sent to.

## 5. School analogy

Routing rules are like the signs in the hallway: they decide which room a visitor is sent to.

## 6. Architecture diagram

**Istio ingress routing**

```mermaid
flowchart LR
  B["Browser"] -->|"HTTPS"| LB["Load balancer or port"]
  LB --> GW["Istio ingress gateway"]
  GW -->|"host home.demo.local"| H["java-home"]
  GW -->|"host app.demo.local"| W["java-web-client"]
  GW -->|"host api.demo.local"| A["java-api-server"]
  GW -->|"host admin.demo.local"| AD["java-admin"]
  GW -->|"host keycloak.demo.local"| KC["Keycloak"]
  G["Gateway resource"] -. "which hosts and ports" .-> GW
  VS["VirtualService resources"] -. "which host goes where" .-> GW
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- Istio with a gateway (see the installation guide).
- Applications with sidecars in the namespace.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Install the entrance rules: `install-gateway-config`.
2. Install the routes: `install-istio-routing`.
3. Make the names resolve on your computer: `configure-demo-hosts`.
4. Check: `check-gateway-routes`, `check-gateway-backends`, `check-route-conflicts`.
5. Test one route: `test-gateway-route`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `HOME_HOST` | `home.demo.local` | Host name of the public home page. |
| `APPLICATION_HOST` | `app.demo.local` | Host name of the web client. |
| `API_HOST` | `api.demo.local` | Host name of the API. |
| `ADMIN_HOST` | `admin.demo.local` | Host name of the administration. |
| `KEYCLOAK_HOST` | `keycloak.demo.local` | Host name of Keycloak. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Install the shared Gateway (hosts, HTTPS with the TLS Secret, HTTP to HTTPS redirect) with the toolkit's Helm chart | `./scripts/21-istio-routing/install-gateway-config.sh --dry-run` | `scripts\21-istio-routing\install-gateway-config.bat --dry-run` |
| Install the routes of the demonstration applications (one VirtualService per host) with the toolkit's Helm chart | `./scripts/21-istio-routing/install-istio-routing.sh --dry-run` | `scripts\21-istio-routing\install-istio-routing.bat --dry-run` |
| Show the hosts-file lines that make the demonstration host names point to the ingress gateway (nothing is changed) | `./scripts/21-istio-routing/configure-demo-hosts.sh` | `scripts\21-istio-routing\configure-demo-hosts.bat` |
| List Istio Gateways with pod selector, listeners, hosts and TLS Secret | `./scripts/21-istio-routing/get-istio-gateways.sh --all-namespaces` | `scripts\21-istio-routing\get-istio-gateways.bat --all-namespaces` |
| List VirtualServices with hosts, gateways, destinations (with weights) and timeouts | `./scripts/21-istio-routing/get-virtual-services.sh --namespace demo` | `scripts\21-istio-routing\get-virtual-services.bat --namespace demo` |
| List DestinationRules with host, TLS mode, subsets and traffic policies | `./scripts/21-istio-routing/get-destination-rules.sh --namespace demo` | `scripts\21-istio-routing\get-destination-rules.bat --namespace demo` |
| Create or update a canary release: a small share of requests goes to the new version of a Service | `./scripts/21-istio-routing/create-canary-route.sh --namespace demo --name java-api-server --host api.demo.local --service java-api-server --stable-version v1 --canary-version v2 --dry-run` | `scripts\21-istio-routing\create-canary-route.bat --namespace demo --name java-api-server --host api.demo.local --service java-api-server --stable-version v1 --canary-version v2 --dry-run` |
| Set the request timeout of a route (how long the proxy waits for the backend before answering 504) | `./scripts/21-istio-routing/configure-request-timeout.sh --namespace demo --name java-api-server --request-timeout 10s --dry-run` | `scripts\21-istio-routing\configure-request-timeout.bat --namespace demo --name java-api-server --request-timeout 10s --dry-run` |
| Set the retry policy of a route (how often and when the proxy tries a failed request again) | `./scripts/21-istio-routing/configure-retries.sh --namespace demo --name java-api-server --retry-attempts 3 --per-try-timeout 2s --dry-run` | `scripts\21-istio-routing\configure-retries.bat --namespace demo --name java-api-server --retry-attempts 3 --per-try-timeout 2s --dry-run` |
| Set a circuit breaker: small connection limits plus removal of failing pods (in the DestinationRule of that Service) | `./scripts/21-istio-routing/configure-circuit-breaker.sh --namespace demo --name java-api-server --dry-run` | `scripts\21-istio-routing\configure-circuit-breaker.bat --namespace demo --name java-api-server --dry-run` |
| Send one HTTPS request through the ingress gateway for a host and path, and report the answer | `./scripts/21-istio-routing/test-gateway-route.sh --host app.demo.local --address 127.0.0.1 --port 8443 --cacert ./certificates/ca.crt` | `scripts\21-istio-routing\test-gateway-route.bat --host app.demo.local --address 127.0.0.1 --port 8443 --cacert .\certificates/ca.crt` |

## 11. Explanation of every command

### `install-gateway-config`

Install the shared Gateway (hosts, HTTPS with the TLS Secret, HTTP to HTTPS redirect) with the toolkit's Helm chart.

Routing rules are like the signs above the aisles: they decide which department a customer is sent to. This script installs the pinned version of the routing rules with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret <credential-name> -o name`
  - `helm upgrade --install <release> <root>/helm/istio-gateway-config --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/21-istio-routing/install-gateway-config.sh`

### `install-istio-routing`

Install the routes of the demonstration applications (one VirtualService per host) with the toolkit's Helm chart.

Routing rules are like the signs above the aisles: they decide which department a customer is sent to. This script installs the pinned version of the routing rules with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm upgrade --install <release> <root>/helm/istio-routing --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/21-istio-routing/install-istio-routing.sh`

### `configure-demo-hosts`

Show the hosts-file lines that make the demonstration host names point to the ingress gateway (nothing is changed).

The hosts file is your computer's private phone book. A line in it makes a made-up name such as app.demo.local point to an address of your choice, without any DNS server.

- **Kind of operation:** reads only
- **Another example:** `./scripts/21-istio-routing/configure-demo-hosts.sh --address 127.0.0.1`

### `get-istio-gateways`

List Istio Gateways with pod selector, listeners, hosts and TLS Secret.

Routing rules are like the signs above the aisles: they decide which department a customer is sent to. This script reads the current routing rules and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get gateways.networking.istio.io [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/21-istio-routing/get-istio-gateways.sh --namespace istio-ingress --output json`

### `get-virtual-services`

List VirtualServices with hosts, gateways, destinations (with weights) and timeouts.

Routing rules are like the signs above the aisles: they decide which department a customer is sent to. This script reads the current routing rules and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get virtualservices.networking.istio.io [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/21-istio-routing/get-virtual-services.sh --all-namespaces --output json`

### `get-destination-rules`

List DestinationRules with host, TLS mode, subsets and traffic policies.

Routing rules are like the signs above the aisles: they decide which department a customer is sent to. This script reads the current routing rules and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get destinationrules.networking.istio.io [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/21-istio-routing/get-destination-rules.sh --all-namespaces`

### `create-canary-route`

Create or update a canary release: a small share of requests goes to the new version of a Service.

A canary release lets a few visitors try the new counter while everyone else uses the old one. If the new counter makes mistakes, only a few visitors noticed and you send everyone back.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: DestinationRule>`
  - `kubectl apply -f <generated manifest: VirtualService>`
- **Another example:** `./scripts/21-istio-routing/create-canary-route.sh --namespace demo --name java-api-server --host api.demo.local --service java-api-server --stable-version v1 --canary-version v2`

### `configure-request-timeout`

Set the request timeout of a route (how long the proxy waits for the backend before answering 504).

The timeout is how long the doorman waits at a counter before telling the visitor 'nobody answered'. Too short and slow answers are cut off (504); too long and visitors queue up.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl patch virtualservices.networking.istio.io <name> --type=json --patch-file=<tmp>/patch.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/21-istio-routing/configure-request-timeout.sh --namespace demo --name java-api-server --request-timeout 10s`

### `configure-retries`

Set the retry policy of a route (how often and when the proxy tries a failed request again).

Routing rules are like the signs above the aisles: they decide which department a customer is sent to. This script sets up the routing rules so the parts of the platform work together.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl patch virtualservices.networking.istio.io <name> --type=json --patch-file=<tmp>/patch.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/21-istio-routing/configure-retries.sh --namespace demo --name java-api-server --retry-attempts 0`

### `configure-circuit-breaker`

Set a circuit breaker: small connection limits plus removal of failing pods (in the DestinationRule of that Service).

A circuit breaker works like the fuse at home: when too much goes wrong it cuts the line for a moment, so that one struggling department does not drag the whole store down with it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get destinationrules.networking.istio.io <name> -o name`
  - `kubectl apply -f <generated manifest: DestinationRule>`
  - `kubectl patch destinationrules.networking.istio.io <name> --type=merge --patch-file=<tmp>/patch.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/21-istio-routing/configure-circuit-breaker.sh --namespace demo --name java-api-server`

### `test-gateway-route`

Send one HTTPS request through the ingress gateway for a host and path, and report the answer.

Routing rules are like the signs above the aisles: they decide which department a customer is sent to. This script runs a controlled experiment against the routing rules and reports whether the result matches what is expected.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `curl --silent --show-error --output <devnull> --max-time <max-time> --resolve <host>:<port>:<address> [--cacert] [<cacert>] --write-out HTTP %{http_code} in %{time_total}s https://<host>:<port><path>`
  - `curl --silent --output <devnull> --max-time <max-time> --resolve <host>:<port>:<address> [--cacert] [<cacert>] --write-out %{http_code} https://<host>:<port><path>`
- **Another example:** `./scripts/21-istio-routing/test-gateway-route.sh --host api.demo.local --path /api/hello --cacert ./certificates/ca.crt --expect-status 200`

## 12. Expected output

| Script | What you should see |
|---|---|
| `install-gateway-config` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `install-istio-routing` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `configure-demo-hosts` | The requested information on standard output. Progress and hints go to standard error. |
| `get-istio-gateways` | A table with one row per item. Columns: NAMESPACE, NAME, SELECTOR, LISTENERS, HOSTS, TLS-SECRET, CREATED. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-virtual-services` | A table with one row per item. Columns: NAMESPACE, NAME, HOSTS, GATEWAYS, DESTINATIONS, TIMEOUT, CREATED. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-destination-rules` | A table with one row per item. Columns: NAMESPACE, NAME, HOST, TLS-MODE, SUBSETS, POLICIES, CREATED. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `create-canary-route` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `configure-request-timeout` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `configure-retries` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `configure-circuit-breaker` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `test-gateway-route` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/21-istio-routing/check-gateway-listeners.sh` - Check that the ingress gateway can serve its Gateways - pods ready, ports exposed, TLS Secrets present.
- `./scripts/21-istio-routing/check-gateway-routes.sh --all-namespaces` - Check that every VirtualService points to a gateway that exists and that serves the route's hosts.
- `./scripts/21-istio-routing/check-gateway-backends.sh --all-namespaces` - Check that every route destination is a Service that exists and has ready endpoints.
- `./scripts/21-istio-routing/check-route-conflicts.sh` - Find competing routing configuration - hosts claimed by several VirtualServices, or served by both routing APIs.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Two VirtualServices for the same host and path. | Istio picks one, and not always the same. `check-route-conflicts` finds them. |
| A route to a Service or port that does not exist. | You get 503. `check-gateway-backends` checks every target. |
| A Gateway selector that matches no gateway pod. | Nothing listens. Compare with ISTIO_GATEWAY_SELECTOR. |
| Retries on requests that change data. | A retried POST can run twice. Retry only what is safe to repeat. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| 404 from the gateway. | `diagnose-404` |
| 503 from the gateway. | `diagnose-503` |
| 504 after a long wait. | `diagnose-504` |
| Nothing answers at all. | `diagnose-ingress-gateway` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Only hosts listed in the Gateway are reachable from outside. Dashboards are not published by default.
- Use HTTPS on the gateway; the demonstration creates its certificate with `create-gateway-certificate`.
- Avoid wildcard hosts: every host you accept is a door.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/21-istio-routing/uninstall-istio-routing.sh --dry-run` - Remove the route release of the demonstration applications.
- `./scripts/21-istio-routing/uninstall-gateway-config.sh --dry-run` - Remove the shared Gateway release (the gateway pods and the TLS Secret are kept).
- `./scripts/45-cleanup/cleanup-demo-hosts.sh` - Show the hosts-file lines of the demonstration, so that you can remove them yourself (nothing is changed).

## 18. Official links

- <https://istio.io/latest/docs/reference/config/networking/gateway/>
- <https://istio.io/latest/docs/concepts/traffic-management/>
- <https://istio.io/latest/docs/reference/config/networking/virtual-service/>
- <https://istio.io/latest/docs/reference/config/networking/destination-rule/>
- <https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/>

---

Next: [Istio Security](17-Istio-Security.md) - Back to the [list of guides](README.md).
