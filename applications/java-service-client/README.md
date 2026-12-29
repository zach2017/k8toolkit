# java-service-client - a program that signs in by itself

**What it is:** a service without users. It signs in at Keycloak with its own
client id and client secret (OAuth 2.0 **Client Credentials**), keeps the
access token in memory, renews it before it expires, and calls
`java-api-server` with it.

**Analogy:** the delivery truck of a grocery store. The driver does not queue
at the customer entrance. The truck has its own delivery pass, shows it at the
office (Keycloak), gets a day ticket (access token) and uses the goods
entrance (the API). When the ticket runs out, the truck fetches a new one.

| | |
|---|---|
| Java / framework | Java 25, Spring Boot 4.2.1 (Spring MVC, Spring Security OAuth2 client, RestClient, Actuator) |
| Port | 8080 (endpoints), 8081 (health and metrics) - on your own computer 9086 / 9087 |
| Sign-in | Keycloak, client `java-service-client` (Client Credentials; service account role `service-reader`) |
| Needs a secret | yes: Kubernetes Secret `java-service-client-oidc`, key `client-secret` |
| Kubernetes Service | `java-service-client` (cluster-internal; **not** routed from the gateway) |

## Endpoints

Each `/call/...` endpoint makes the program call the API and returns a report.

| Address | What it shows | Expected |
|---|---|---|
| `GET /` | what the application is and its endpoints | 200 |
| `GET /call/hello` | the public greeting of the API | 200 |
| `GET /call/products` | a call that needs the role `service-reader` | 200 |
| `GET /call/identity` | what the API reads from the token, and the mesh identity it saw | 200 |
| `GET /call/inventory` | a call the service account has **no** right to | 502, report says 403 |
| `GET /token/status` | is a token cached, and until when | 200 (never the token) |

A report looks like this:

```json
{"ok": false, "target": "GET http://java-api-server:8080/api/inventory", "status": 403, "attempts": 1,
 "durationMillis": 14, "data": null, "error": "forbidden",
 "hint": "The token is valid, but the service account lacks the role for this request. ..."}
```

Status of the endpoint itself: **200** the call worked, **502** the API or
Keycloak refused or failed, **504** nobody answered.

## What it demonstrates

| Topic | Where |
|---|---|
| Client Credentials flow | `ClientCredentialsConfig` |
| Secure secret loading | `OidcProperties.resolvedClientSecret()`: environment variable from a Kubernetes Secret, or a mounted file; never logged; start fails without it |
| Token acquisition, caching, renewal | `TokenSource`: one token in memory, renewed when it expires within a minute, dropped after a 401 |
| Calling a protected service | `GroceryApi` |
| Istio mutual TLS | the address is plain `http://`; the sidecars encrypt and identify. `/call/identity` shows `meshPeer` |
| Retries | only for "no answer" and 5xx, at most `APP_API_RETRY_MAX_ATTEMPTS`, with a growing pause |
| Timeouts | connection and response timeouts for the API and for Keycloak |
| Structured errors | `CallReport` with `error` and `hint` |

## Settings

| Environment variable | Default | Meaning |
|---|---|---|
| `APP_OIDC_ISSUER_URI` | `https://keycloak.demo.local/realms/demorealm` | public address of the realm |
| `APP_OIDC_INTERNAL_ISSUER_URI` | empty | realm address inside the cluster (token requests go there) |
| `APP_OIDC_CLIENT_ID` | `java-service-client` | Keycloak client |
| `APP_OIDC_CLIENT_SECRET` | none | client secret (from the Kubernetes Secret) |
| `APP_OIDC_CLIENT_SECRET_FILE` | none | alternative: file that holds the secret |
| `APP_OIDC_SCOPES` | empty | scopes; empty = default scopes of the client |
| `APP_OIDC_CONNECT_TIMEOUT`, `APP_OIDC_READ_TIMEOUT` | `2s`, `5s` | timeouts of the token request |
| `APP_API_BASE_URL` | `http://localhost:9084` | address of the API (`http://java-api-server:8080` in the cluster) |
| `APP_API_CONNECT_TIMEOUT`, `APP_API_READ_TIMEOUT` | `2s`, `5s` | timeouts of API calls |
| `APP_API_RETRY_MAX_ATTEMPTS` | `3` | attempts in total (1 = no retries, at most 10) |
| `APP_API_RETRY_BACKOFF` | `500ms` | pause before the 2nd attempt; doubled, tripled ... afterwards |

## Try it

```bash
scripts/31-sso/test-client-credentials.sh --namespace demo
scripts/31-sso/test-service-account-access.sh --namespace demo
```

## Build, test, run, deploy

```bash
scripts/29-java-build/test-java-project.sh --name java-service-client
scripts/29-java-build/build-java-docker-image.sh --name java-service-client --tag 1.0.0
scripts/26-keycloak-clients/create-keycloak-client-secret.sh --client java-service-client --app-namespace demo   # once, before install-keycloak-realm
scripts/30-java-deploy/deploy-java-service-client.sh --namespace demo --tag 1.0.0 --profile kind
```

## Security notes

* The secret is sent to Keycloak in the Authorization header of the token
  request, never in an address, and never appears in a log or a report.
* No endpoint returns a token.
* The endpoints are open inside the cluster because they only read
  demonstration data. Do not route this application from the gateway. In a
  shared cluster restrict callers (`allow-service-account`, NetworkPolicy).
* Rotating the secret: `rotate-keycloak-client-secret --client java-service-client`
  (new value in the Kubernetes Secrets and in Keycloak together), then
  `restart-java-application --name java-service-client`.

## Test status

The tests in `src/test` could not be run where this toolkit was produced (no
JDK 25 and no access to Maven Central there). Run `test-java-project` on your
computer; see `TEST-RESULTS.md` at the root of the toolkit.
