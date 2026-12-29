# istio-security

Istio security policies for one namespace, switched on in stages.

**In simple words:** three guards stand in a row.

1. **Mutual TLS** checks the *badge of the caller's computer*: only workloads
   with a mesh identity may connect, and the line is encrypted.
2. **Token checking (JWT)** checks the *hall pass of the person*: is the token
   real, issued by our Keycloak, and meant for this API?
3. **Authorization** decides *what that caller may do*: which workload may
   call which path, and which role is needed.

| Stage | Object | Default |
|---|---|---|
| `stages.mtls` | `PeerAuthentication` (namespace `default`, plus exceptions) | on, `STRICT` |
| `stages.jwt` | `RequestAuthentication` per workload | off |
| `stages.authorization` | `AuthorizationPolicy` allow rules | off |
| `stages.defaultDeny` | `AuthorizationPolicy` `default-deny` (`spec: {}`) | off - enable last |

## Apply in stages

```bash
scripts/22-istio-security/install-istio-security.sh --namespace demo                      # stage 1
scripts/23-mtls/verify-mtls.sh --namespace demo
scripts/22-istio-security/install-istio-security.sh --namespace demo --stage jwt          # stage 2
scripts/22-istio-security/test-jwt-authentication.sh --namespace demo
scripts/22-istio-security/install-istio-security.sh --namespace demo --stage authorization  # stage 3
scripts/22-istio-security/test-authorization-policy.sh --namespace demo
scripts/22-istio-security/create-default-deny-policy.sh --namespace demo                  # last
```

The chart refuses `defaultDeny` without the authorization stage: a default
deny with no allow rules answers every request with HTTP 403.

## Things people get wrong

* **RequestAuthentication does not require a token.** It only rejects
  *invalid* tokens. A request with no token passes it. Requiring a token is
  the job of an AuthorizationPolicy (`when: request.auth.claims[iss]`, or
  `requestPrincipals`).
* **RequestAuthentication is not a login page.** It never redirects a browser
  to Keycloak. Browser login is done by the application (Spring Security,
  Option A) or by OAuth2 Proxy at the gateway (Option B).
* **HTTP 200 does not prove mutual TLS.** In `PERMISSIVE` mode plain-text calls
  also succeed. Use `verify-mtls`.
* **`issuer` must equal the token's `iss` exactly**, while `jwksUri` should be
  an address istiod can reach and trust - the in-cluster Keycloak Service.
  Keycloak's HTTP port therefore gets a port-level `PERMISSIVE` exception in
  the `identity` namespace (istiod has no sidecar). That exception is created
  by `scripts/22-istio-security/allow-keycloak-jwks.sh` and explained there.

## Values

| Value | Meaning |
|---|---|
| `mtls.mode`, `mtls.exceptions[]` | namespace mode and documented per-workload or per-port exceptions |
| `jwt.issuer`, `jwt.jwksUri`, `jwt.audiences` | what a valid token looks like |
| `jwt.workloads[]` | which workloads validate tokens |
| `authorization.policies[]` | allow (and targeted deny) rules in Istio's own format |
| `authorization.allowMetricsAndProbes` | keep probes and Prometheus working on the management ports |

| Symptom | Likely cause | Check with |
|---|---|---|
| HTTP 403 `RBAC: access denied` | no allow rule matches the caller | `diagnose-403`, `test-authorization-policy` |
| HTTP 401 `Jwt issuer is not configured` | `iss` differs from `jwt.issuer` | `check-oidc-issuer`, `diagnose-jwt` |
| HTTP 401 `Jwks doesn't have key` | istiod cannot fetch `jwksUri` | `check-jwks`, `allow-keycloak-jwks` |
| HTTP 503 after enabling STRICT | a caller has no sidecar | `diagnose-mtls`, `verify-sidecars` |
