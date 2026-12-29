# 22-istio-security - Istio JWT validation and authorization policies

Decide WHO may call WHAT inside the mesh, in three layers that are switched
on one after another so that nobody is locked out by accident:

  1. Mutual TLS (category 23-mtls)   which WORKLOAD is calling - a mesh identity
  2. RequestAuthentication           is the user's TOKEN genuine (issuer, signature, audience)
  3. AuthorizationPolicy             may this workload / this user do this request

How the two token objects work together:
  - RequestAuthentication only CHECKS tokens. A bad token is refused with
    HTTP 401. A request with NO token passes it untouched.
  - AuthorizationPolicy REQUIRES things. To demand a token, write a rule on
    the token (requestPrincipals, or a claim). A refused request gets HTTP 403.
  - Neither of them ever shows a login page. Browser sign-in is the job of
    the application (Spring Security) or of OAuth2 Proxy at the gateway.

Staged roll-out used by the scripts: add ALLOW rules, test them with
test-authorization-policy, and only then add the default deny
(create-default-deny-policy), which refuses whatever no rule allows.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `install-istio-security` | Install the demonstration's security policies with the toolkit's Helm chart, one stage at a time. | Yes | `./install-istio-security.sh --namespace demo --dry-run` |
| `uninstall-istio-security` | Remove the demonstration's security policy release (workloads then accept every caller again). | Yes (asks first) | `./uninstall-istio-security.sh --namespace demo --dry-run` |
| `allow-keycloak-jwks` | Let istiod download Keycloak's token-signing keys by accepting plain HTTP on Keycloak's port 8080 (a documented exception to STRICT mutual TLS). | Yes | `./allow-keycloak-jwks.sh --dry-run` |
| `create-request-authentication` | Create or update a RequestAuthentication - tell a workload's sidecar how to check bearer tokens (issuer, keys, audience). | Yes | `./create-request-authentication.sh --namespace demo --name java-api-server --app java-api-server --audience java-api-server --dry-run` |
| `get-request-authentication` | List RequestAuthentications with workload selector, issuer, audiences and key address. | No | `./get-request-authentication.sh --namespace demo` |
| `delete-request-authentication` | Delete a RequestAuthentication (the workload then no longer checks tokens). | Yes (asks first) | `./delete-request-authentication.sh --namespace demo --name partner-api --dry-run` |
| `create-authorization-policy` | Create or update an AuthorizationPolicy from its parts - who (workload or token identity), what (method, path, port) and which token claims. | Yes | `./create-authorization-policy.sh --namespace demo --name api-readers --app java-api-server --principal cluster.local/ns/demo/sa/java-web-client --method GET --path '/api/*' --dry-run` |
| `get-authorization-policies` | List AuthorizationPolicies with action, workload selector and a summary of their rules. | No | `./get-authorization-policies.sh --namespace demo` |
| `describe-authorization-policy` | Show one AuthorizationPolicy in full. | No | `./describe-authorization-policy.sh --namespace demo --name allow-callers-to-api` |
| `delete-authorization-policy` | Delete an AuthorizationPolicy. | Yes (asks first) | `./delete-authorization-policy.sh --namespace demo --name api-readers --dry-run` |
| `create-default-deny-policy` | Last stage: refuse every request in the namespace that no ALLOW policy permits. | Yes | `./create-default-deny-policy.sh --namespace demo --dry-run` |
| `check-authorization-policies` | Check a namespace's authorization set-up for the usual mistakes (rules that can never match, missing token validation, no default deny). | No | `./check-authorization-policies.sh --namespace demo` |
| `test-authorization-policy` | Send one request from a test pod to a Service and compare the HTTP status with what the policies should produce. | No | `./test-authorization-policy.sh --namespace demo --service java-api-server --path /api/hello --expect-status 200` |
| `test-jwt-authentication` | Test token checking on a Service with three requests - no token, a forged token and (optionally) a real token. | No | `./test-jwt-authentication.sh --namespace demo --service java-api-server --path /api/profile` |
| `generate-authorization-report` | Write a report of every authentication and authorization object of a namespace (for reviews and audits). | No | `./generate-authorization-report.sh --namespace demo --output markdown --output-file ./reports/authorization-demo.md` |
| `allow-service-account` | Create or update an ALLOW policy for calls from named service accounts (workload identities). | Yes | `./allow-service-account.sh --namespace demo --name allow-service-account --app java-api-server --service-account java-web-client --service-account java-service-client --dry-run` |
| `allow-namespace` | Create or update an ALLOW policy for calls from whole namespaces. | Yes | `./allow-namespace.sh --namespace demo --name allow-namespace --app java-api-server --from-namespace istio-ingress --from-namespace demo --dry-run` |
| `allow-jwt-principal` | Create or update an ALLOW policy for requests that carry a valid token (optionally of one user, optionally only for some paths). | Yes | `./allow-jwt-principal.sh --namespace demo --name allow-jwt-principal --app java-api-server --path '/api/products/*' --dry-run` |
| `allow-jwt-role` | Create or update an ALLOW policy for requests whose token carries one of the given roles. | Yes | `./allow-jwt-role.sh --namespace demo --name allow-jwt-role --app java-api-server --role admin --path '/api/admin/*' --dry-run` |
| `allow-http-method` | Create or update an ALLOW policy for requests with the given HTTP methods (from any caller). | Yes | `./allow-http-method.sh --namespace demo --name allow-http-method --app java-api-server --method GET --method HEAD --dry-run` |
| `allow-http-path` | Create or update an ALLOW policy for requests for the given paths (from any caller). | Yes | `./allow-http-path.sh --namespace demo --name allow-http-path --app java-api-server --path /api/hello --dry-run` |
| `deny-http-path` | Create or update a DENY policy that refuses the given paths for everyone (for example administrative endpoints). | Yes | `./deny-http-path.sh --namespace demo --name deny-actuator --app java-api-server --path '/actuator/*' --dry-run` |

More: [docs/17-Istio-Security.md](../../docs/17-Istio-Security.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://istio.io/latest/docs/concepts/security/>
- <https://istio.io/latest/docs/reference/config/security/request_authentication/>
- <https://istio.io/latest/docs/reference/config/security/authorization-policy/>
- <https://istio.io/latest/docs/tasks/security/authorization/authz-jwt/>
