# java-api-server - the grocery store API

**What it is:** a REST API with products, prices and stock. It has no web
pages and no login form. It only answers requests that carry a valid access
token from Keycloak, and it decides by the roles in the token what the caller
may do.

**Analogy:** the stock room of a grocery store. There is no cashier who asks
who you are. You show the badge you got at the front desk (Keycloak). The
guard checks that the badge is genuine, meant for this store and still valid,
and which doors it opens.

| | |
|---|---|
| Java / framework | Java 25, Spring Boot 4.2.1 (Spring MVC, Spring Security resource server, Actuator) |
| Port | 8080 (API), 8081 (health and metrics) - on your own computer 9084 / 9085 |
| Sign-in | none: bearer tokens only (`Authorization: Bearer ...`) |
| Keycloak client | `java-api-server` (a resource server; it never logs anyone in) |
| Kubernetes Service | `java-api-server`, routed from `https://api.demo.local` |

## Endpoints

| Method and address | Needs | Answer |
|---|---|---|
| `GET /api/hello` | nothing (public) | a greeting; proves the API is reachable |
| `GET /api/profile` | scope `profile` | user name, name, e-mail, roles, groups |
| `GET /api/products` | role `user` or `viewer` | all products |
| `GET /api/products/{id}` | role `user` or `viewer` | one product |
| `GET /api/prices` | role `user` or `viewer` | names and prices |
| `GET /api/inventory` | role `user` or `developer` | stock per product and in total |
| `POST /api/products` | role `developer` | creates a product (201 + `Location`) |
| `PUT /api/products/{id}` | role `developer` | changes a product |
| `DELETE /api/products/{id}` | role `admin` | deletes a product (204) |
| `GET /api/admin/status` | role `admin` | uptime, Java version, memory |
| `GET /api/security/identity` | any valid token | what the token says about the caller |

Start data: Milk 3.49 (20), Bread 2.25 (50), Eggs 4.99 (30). The data lives in
memory: it is reset when the pod restarts, and every pod has its own copy.

### Who may do what - the explicit table

Roles do not inherit by magic. `Permissions.java` lists every permission of
every role, including what the administrator may do:

| Role | read products | read stock | write products | delete products | administration |
|---|---|---|---|---|---|
| `viewer` | yes | | | | |
| `user` | yes | yes | | | |
| `developer` | yes | yes | yes | | |
| `admin` | yes | yes | yes | yes | yes |
| `service-reader` (programs) | yes | | | | |
| `service-writer` (programs) | yes | | yes | | |

### What is checked on every token

1. **Signature** - with Keycloak's public keys (downloaded when the first token arrives, again after a key rotation).
2. **Issuer** - must be exactly `APP_OIDC_ISSUER_URI`.
3. **Audience** - `aud` must contain `java-api-server`.
4. **Time** - not expired, not used before it is valid (60 seconds tolerance).
5. **Roles and scopes** - per endpoint, see the table.

Answers when something is wrong: **401** (no token or not valid) or **403**
(valid token, not allowed) as JSON with a `WWW-Authenticate` header. The API
never redirects to a login page.

## Settings

| Environment variable | Default | Meaning |
|---|---|---|
| `APP_OIDC_ISSUER_URI` | `https://keycloak.demo.local/realms/demorealm` | issuer as written in the tokens (public address) |
| `APP_OIDC_INTERNAL_ISSUER_URI` | empty | realm address the pod can reach (for the keys), e.g. `http://keycloak.identity.svc.cluster.local:8080/realms/demorealm` |
| `APP_OIDC_JWK_SET_URI` | empty | full key set address for other identity providers |
| `APP_OIDC_AUDIENCE` | `java-api-server` | required audience |
| `SPRING_PROFILES_ACTIVE` | `local` | `local`, `kind`, `aks`, `generic`, `production`, `test` |

The API needs **no secret**: it only reads Keycloak's public keys.

## Try it

```bash
# no token: 401
scripts/30-java-deploy/test-java-api.sh --namespace demo

# with a token (the token is written to a private file, never to the screen)
scripts/31-sso/get-access-token.sh --client java-service-client --token-file ./output/service.token
scripts/30-java-deploy/test-java-api.sh --namespace demo --token-file ./output/service.token
scripts/31-sso/test-role-access.sh --namespace demo
```

## Build, test, run

```bash
scripts/29-java-build/test-java-project.sh --name java-api-server
scripts/29-java-build/build-java-application.sh --name java-api-server
scripts/29-java-build/run-java-application.sh --name java-api-server      # http://localhost:9084/api/hello
# or: ./mvnw test && ./mvnw package && java -jar target/java-api-server.jar
```

## Container image and deployment

```bash
scripts/29-java-build/build-java-docker-image.sh --name java-api-server --tag 1.0.0
scripts/30-java-deploy/deploy-java-api-server.sh --namespace demo --tag 1.0.0 --profile kind
```

## Metrics

Besides the standard JVM and HTTP metrics (`http_server_requests_seconds_*`,
label `application="java-api-server"`):

| Metric | Meaning |
|---|---|
| `grocery_products` | products on the shelf |
| `grocery_product_changes_total{action}` | products created, updated, deleted |

## Security notes

* No session, no cookie, CSRF protection not needed (nothing rides on a cookie).
* Request bodies are validated; errors are RFC 9457 problem details without stack traces.
* Istio can check the same tokens at the sidecar (`RequestAuthentication`,
  `AuthorizationPolicy`). The API checks them again itself - two locks.
* `meshPeer` in `/api/security/identity` comes from the sidecar's
  `X-Forwarded-Client-Cert` header. It is only displayed, never used for a decision.

## Test status

The tests in `src/test` could not be run where this toolkit was produced (no
JDK 25 and no access to Maven Central there). Run `test-java-project` on your
computer; see `TEST-RESULTS.md` at the root of the toolkit.
