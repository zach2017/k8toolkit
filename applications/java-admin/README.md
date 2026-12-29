# java-admin - the administrator-only application

**What it is:** a small web application that only users with the role `admin`
may use. It shows whether the applications are healthy, who you are and what
your token allows, and a list of security events (sign-ins, sign-outs, refused
attempts).

**Analogy:** the staff room of a school. The door has the same lock as every
classroom (sign in at Keycloak), but only a pass that says "admin" opens it.
Everybody else is told that the room is not for them, and the attempt is
written into the visitor book.

| | |
|---|---|
| Java / framework | Java 25, Spring Boot 4.2.1 (Spring MVC, Thymeleaf, Spring Security OAuth2 client, RestClient, Actuator) |
| Port | 8080 (pages), 8081 (health and metrics) - on your own computer 9088 / 9089 |
| Sign-in | Keycloak, client `java-admin` (Authorization Code with PKCE) |
| Needs a secret | yes: Kubernetes Secret `java-admin-oidc`, key `client-secret` |
| Kubernetes Service | `java-admin`, routed from `https://admin.demo.local` |

## Pages

| Address | Who | What |
|---|---|---|
| `/` | everybody | start page; says clearly whether you are allowed in |
| `/dashboard` | role `admin` | health of the applications, administration status of the API |
| `/identity` | role `admin` | your identity here and what the API reads from your token |
| `/events` | role `admin` | the security events of this application |
| `POST /events/clear` | role `admin` + CSRF token | the restricted action: empty the list (recorded itself) |
| `POST /logout` | signed in | ends the session here and in Keycloak |
| `/access-denied` | everybody | shown with HTTP 403 to signed-in users without the role |

## What "administrator only" means here

* **Anonymous visitor** - is sent to Keycloak to sign in.
* **Signed in, not an administrator** (for example `user1`) - gets the
  "access denied" page with HTTP 403. An `ACCESS_DENIED` event is recorded.
* **Administrator** (`admin`, group `administrators`) - gets in.

The role is checked on the server for every request. The menu is only hidden
for convenience. The API checks the role once more for `/api/admin/status`.

## Security events

| Event | When |
|---|---|
| `SIGN_IN` | a sign-in through Keycloak succeeded |
| `SIGN_IN_FAILED` | Keycloak sent the browser back with an error |
| `ACCESS_DENIED` | a signed-in user without the role opened a protected address |
| `SIGN_OUT` | a user signed out |
| `EVENTS_CLEARED` | an administrator emptied the list |

Each event is also one log line starting with `security-event`. Line breaks
are removed from names and addresses, so nobody can forge log lines. The list
in memory holds the newest 200 events of one pod: a demonstration, not an
audit log.

## Settings

| Environment variable | Default | Meaning |
|---|---|---|
| `APP_OIDC_ISSUER_URI` | `https://keycloak.demo.local/realms/demorealm` | public address of the realm |
| `APP_OIDC_INTERNAL_ISSUER_URI` | empty | realm address inside the cluster |
| `APP_OIDC_CLIENT_ID` | `java-admin` | Keycloak client |
| `APP_OIDC_CLIENT_SECRET` / `APP_OIDC_CLIENT_SECRET_FILE` | none | client secret, or a file that holds it |
| `APP_OIDC_SCOPES` | `openid,profile,email` | scopes |
| `APP_OIDC_REDIRECT_URI` | address used by the browser + `/login/oauth2/code/keycloak` | redirect address |
| `APP_API_BASE_URL` | `http://localhost:9084` | address of java-api-server |
| `APP_HEALTH_TARGETS` | the four demonstration applications | `name=address` pairs separated by commas |
| `APP_SESSION_TIMEOUT` | `15m` | signed out after this time without a click |
| `SPRING_PROFILES_ACTIVE` | `local` | `local`, `kind`, `aks`, `generic`, `production`, `test` |

`APP_HEALTH_TARGETS` is set by the operator. A user of the page cannot make
the application call any other address.

## Build, test, run, deploy

```bash
scripts/29-java-build/test-java-project.sh --name java-admin
scripts/29-java-build/build-java-docker-image.sh --name java-admin --tag 1.0.0
scripts/26-keycloak-clients/create-keycloak-client-secret.sh --client java-admin --app-namespace demo   # once, before install-keycloak-realm
scripts/30-java-deploy/deploy-java-admin.sh --namespace demo --tag 1.0.0 --profile kind
scripts/31-sso/test-role-access.sh --namespace demo
```

Sessions live in the memory of the pod: run one replica.

## Test status

The tests in `src/test` could not be run where this toolkit was produced (no
JDK 25 and no access to Maven Central there). Run `test-java-project` on your
computer; see `TEST-RESULTS.md` at the root of the toolkit.
