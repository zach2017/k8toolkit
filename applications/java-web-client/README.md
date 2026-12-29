# java-web-client - the web application with sign-in

**What it is:** a web application for people. It signs you in with Keycloak
(OpenID Connect, Authorization Code flow with PKCE), shows your profile, roles
and groups, and reads the grocery list from `java-api-server` with your access
token.

**Analogy:** a classroom in a school with a front office. The classroom does
not check passports. It sends you to the front office (Keycloak), which knows
you and hands you a hall pass. With the pass the classroom lets you in - and
the same pass opens the library next door (the API).

| | |
|---|---|
| Java / framework | Java 25, Spring Boot 4.2.1 (Spring MVC, Thymeleaf, Spring Security OAuth2 client, RestClient, Actuator) |
| Port | 8080 (pages), 8081 (health and metrics) - on your own computer 9082 / 9083 |
| Sign-in | Keycloak, client `java-web-client` (confidential client, Authorization Code with PKCE) |
| Needs a secret | yes: Kubernetes Secret `java-web-client-oidc`, key `client-secret` |
| Kubernetes Service | `java-web-client`, routed from `https://app.demo.local` |

## Pages

| Address | Who | What |
|---|---|---|
| `/` | everybody | start page with **Sign in with Keycloak** |
| `/profile` | signed in | user name, name, e-mail, roles, groups |
| `/products` | role `viewer`, `user`, `developer` or `admin` | the grocery list from the API |
| `POST /products` | page: same roles; **API: `developer`** | add a product |
| `POST /products/{id}/delete` | page: same roles; **API: `admin`** | delete a product |
| `/session` | signed in | when you were signed in, when the session ends |
| `/session/keepalive` | signed in | used by the "Stay signed in" button |
| `POST /logout` | signed in | ends the session here **and** in Keycloak |
| `/access-denied`, `/error` | everybody | readable error pages |

The menu only shows what your roles allow. That is a convenience, not the
protection: the API checks the token and the roles again for every call.

## How the sign-in works

1. You open a protected page. The application sends your browser to Keycloak
   (`.../protocol/openid-connect/auth`) with a PKCE challenge.
2. You sign in **at Keycloak**. This application never sees your password.
3. Keycloak sends the browser back to `/login/oauth2/code/keycloak` with a one-time code.
4. The pod swaps the code for tokens in a direct call to Keycloak (client
   secret + PKCE verifier).
5. The ID token says who you are (`preferred_username`, `roles`, `groups`).
   The access token is kept in your session and sent to the API.

Two Keycloak addresses are used on purpose: the **browser** uses the public
one (`APP_OIDC_ISSUER_URI`), the **pod** the cluster-internal one
(`APP_OIDC_INTERNAL_ISSUER_URI`).

## Settings

| Environment variable | Default | Meaning |
|---|---|---|
| `APP_OIDC_ISSUER_URI` | `https://keycloak.demo.local/realms/demorealm` | public address of the realm (the issuer in the tokens) |
| `APP_OIDC_INTERNAL_ISSUER_URI` | empty | realm address inside the cluster, e.g. `http://keycloak.identity.svc.cluster.local:8080/realms/demorealm` |
| `APP_OIDC_CLIENT_ID` | `java-web-client` | Keycloak client |
| `APP_OIDC_CLIENT_SECRET` | none | client secret (from the Kubernetes Secret) |
| `APP_OIDC_CLIENT_SECRET_FILE` | none | alternative: file that holds the secret |
| `APP_OIDC_SCOPES` | `openid,profile,email` | scopes |
| `APP_OIDC_REDIRECT_URI` | address used by the browser + `/login/oauth2/code/keycloak` | set it when the gateway is reached on an unusual port |
| `APP_API_BASE_URL` | `http://localhost:9084` | address of java-api-server (`http://java-api-server:8080` in the cluster) |
| `APP_SESSION_TIMEOUT` | `30m` | signed out after this time without a click |
| `APP_LINK_HOME`, `APP_LINK_ADMIN` | demo hosts | links in the menu |
| `SPRING_PROFILES_ACTIVE` | `local` | `local`, `kind`, `aks`, `generic`, `production`, `test` |

The application stops at start with a clear message when no client secret is
set. The secret is never logged and never written into a file of this project.

The redirect address must be registered in the Keycloak client. The realm of
this toolkit registers exactly `https://app.demo.local/login/oauth2/code/keycloak`
(no wildcards).

## Sessions

* Sessions live in the memory of the pod. Run **one replica**, or sign-ins are
  lost when a request reaches another pod.
* The session cookie is `HttpOnly`, `SameSite=Lax` and (in a cluster) `Secure`.
* A banner warns two minutes before the session ends.
* Logout ends the session here and the single sign-on session in Keycloak.

## Build, test, run, deploy

```bash
scripts/29-java-build/test-java-project.sh --name java-web-client
scripts/29-java-build/build-java-docker-image.sh --name java-web-client --tag 1.0.0
scripts/26-keycloak-clients/create-keycloak-client-secret.sh --client java-web-client --app-namespace demo   # once, before install-keycloak-realm
scripts/30-java-deploy/deploy-java-web-client.sh --namespace demo --tag 1.0.0 --profile kind
scripts/31-sso/test-sso-login.sh --namespace demo
```

Run on your own computer (needs a reachable Keycloak with `http://localhost:9082/login/oauth2/code/keycloak`
as an allowed redirect address): put the client secret into a private file and
start with `APP_OIDC_CLIENT_SECRET_FILE=/path/to/file ./mvnw spring-boot:run`.
Do not type the secret on the command line.

## Security notes

* Authorization Code flow with PKCE (S256); no password grant, no implicit flow.
* CSRF protection is on; every form carries a token.
* Content-Security-Policy allows only the packaged styles and scripts.
* Tokens are never shown on a page and never logged.

## Test status

The tests in `src/test` could not be run where this toolkit was produced (no
JDK 25 and no access to Maven Central there). Run `test-java-project` on your
computer; see `TEST-RESULTS.md` at the root of the toolkit.
