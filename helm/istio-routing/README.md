# istio-routing

The routes of the demonstration: which public host name leads to which
Service, with timeouts and retries.

**In simple words:** the gateway is the front door; a route is the sign inside
that says "bakery: aisle 3". Each host name gets exactly one sign.

| Host | Goes to |
|---|---|
| `home.demo.local` | `java-home:8080` |
| `app.demo.local` | `java-web-client:8080` |
| `api.demo.local` | `java-api-server:8080` |
| `admin.demo.local` | `java-admin:8080` |
| `keycloak.demo.local` | `keycloak.identity.svc.cluster.local:8080` (without `/admin`, `/metrics`, `/health`) |

| Value | Meaning |
|---|---|
| `gateway` | `NAMESPACE/NAME` of the Gateway the routes attach to |
| `routes[]` | simple `host -> service:port` routes (one VirtualService each) |
| `defaults.timeout`, `defaults.retries` | applied to every simple route |
| `virtualServices[]`, `destinationRules[]`, `serviceEntries[]` | advanced objects in Istio's own format (canary weights, subsets, circuit breakers, external services) |

The chart refuses two simple routes for the same host and the catch-all host
`*`: competing routes are the most common cause of "it worked yesterday".

```bash
scripts/21-istio-routing/install-istio-routing.sh --profile kind
scripts/21-istio-routing/check-route-conflicts.sh
```

| Symptom | Likely cause | Check with |
|---|---|---|
| HTTP 404 | host name or path matches no route; wrong `Host` header | `diagnose-404`, `check-gateway-routes` |
| HTTP 503 | route is fine, backend has no ready pod, or mTLS mismatch | `diagnose-503` |
| HTTP 504 | backend slower than the route timeout | `diagnose-504`, `configure-request-timeout` |
| two answers for one host | another VirtualService claims the host | `check-route-conflicts` |
