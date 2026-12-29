# 31-sso - Single Sign-On

Set up and test single sign-on (SSO) for the demonstration: sign in once at
Keycloak, be known in every application.

Two ways to sign users in are supported and documented:

  Option A  Each web application signs users in itself (Spring Security,
            OpenID Connect, Authorization Code flow with PKCE). This is what
            java-web-client and java-admin do. Scripts: configure-sso,
            configure-oidc-client, configure-oidc-resource-server.

  Option B  The gateway signs users in for applications that have no login
            code of their own. OAuth2 Proxy does the sign-in; Istio asks it
            before every request (external authorization). Scripts:
            install-oauth2-proxy, configure-external-authorization,
            configure-gateway-authentication.

Two things that are often confused:
  - CHECKING a token (Istio RequestAuthentication, Spring resource server)
    only looks at a token that is already in the request. It never shows a
    login page. It is right for APIs, which answer 401 or 403.
  - SIGNING IN a person in a browser needs redirects to Keycloak, a session
    and cookies. That is Option A or Option B, never RequestAuthentication
    alone.

The tests sign the demonstration users in the same way a browser does
(Authorization Code flow with PKCE, run with curl inside a test pod). The
password grant stays switched off. Passwords and client secrets are read
from Kubernetes Secrets and travel on standard input only; tokens are
written to private files and never shown.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `configure-sso` | Prepare single sign-on for the demonstration applications (Option A) - client secrets, user passwords, realm, and a check. | Yes | `./configure-sso.sh --namespace demo --dry-run` |
| `configure-oidc-client` | Make one sign-in client ready - its secret in Kubernetes and its redirect address in Keycloak. | Yes | `./configure-oidc-client.sh --namespace demo --client java-web-client --dry-run` |
| `configure-oidc-resource-server` | Let the service mesh check access tokens for the API in addition to the application (an Istio RequestAuthentication). | Yes | `./configure-oidc-resource-server.sh --namespace demo --dry-run` |
| `create-oauth2-proxy-secret` | Create the Secret OAuth2 Proxy needs - client id, client secret and a random cookie secret (Option B). | Yes | `./create-oauth2-proxy-secret.sh --dry-run` |
| `install-oauth2-proxy` | Install OAuth2 Proxy, the sign-in helper for the gateway (Option B), wired to the Keycloak realm. | Yes | `./install-oauth2-proxy.sh --dry-run` |
| `get-oauth2-proxy-status` | Show whether OAuth2 Proxy is installed and ready, and whether the mesh knows it as an external authorizer. | No | `./get-oauth2-proxy-status.sh ` |
| `configure-external-authorization` | Register OAuth2 Proxy as an external authorizer in Istio's mesh configuration (Option B, step 2). | Yes | `./configure-external-authorization.sh --dry-run` |
| `configure-gateway-authentication` | Protect one host at the gateway - every browser request must be signed in through OAuth2 Proxy (Option B, step 3). | Yes | `./configure-gateway-authentication.sh --host kiali.demo.local --service kiali --service-namespace istio-system --port 20001 --dry-run` |
| `check-oidc-discovery` | Check the addresses and settings Keycloak publishes for a realm (the OpenID Connect discovery document). | No | `./check-oidc-discovery.sh ` |
| `check-oidc-issuer` | Compare the issuer in three places - Keycloak, the applications and the mesh. They must be identical, character by character. | No | `./check-oidc-issuer.sh --namespace demo` |
| `check-oidc-audience` | Check that tokens for the API carry its name as audience, and that the API asks for it. | No | `./check-oidc-audience.sh --namespace demo` |
| `check-oidc-redirect` | Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one. | No | `./check-oidc-redirect.sh --namespace demo` |
| `check-jwks` | Check that Keycloak publishes its signing keys and that the applications and the mesh fetch them from an address they can reach. | No | `./check-jwks.sh --namespace demo` |
| `get-access-token` | Fetch a token from Keycloak into a private file - for a program (client credentials) or for a demonstration user (browser-style sign-in). | No | `./get-access-token.sh --namespace demo --token-file ./output/service.token` |
| `decode-jwt` | Show what is written in a token (issuer, user, roles, audience, expiry) without printing the token itself. | No | `./decode-jwt.sh --token-file ./output/user1.token` |
| `test-client-credentials` | Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call. | No | `./test-client-credentials.sh --namespace demo` |
| `test-service-account-access` | Test what a program may and may not do - the service account reads products, but neither stock nor administration data. | No | `./test-service-account-access.sh --namespace demo` |
| `test-oidc-login` | Sign one demonstration user in like a browser does and check the tokens Keycloak returns. | No | `./test-oidc-login.sh --namespace demo` |
| `test-sso-login` | Test the whole sign-in journey - public page, redirect to Keycloak, sign-in, and a call to the API with the user's token. | No | `./test-sso-login.sh --namespace demo` |
| `test-sso-logout` | Test that a logout really ends the Keycloak session - afterwards the refresh token is refused. | No | `./test-sso-logout.sh --namespace demo` |
| `test-session-expiration` | Show every clock of a sign-in (session and token lifetimes) and check that they are sensible and that old tokens are refused. | No | `./test-session-expiration.sh --namespace demo` |
| `test-api-authentication` | Test that the API tells callers apart - no token, a forged token, an outdated token and a real token. | No | `./test-api-authentication.sh --namespace demo` |
| `test-api-authorization` | Test that the API gives one user exactly the rights of the user's roles - reading, stock, and administration data. | No | `./test-api-authorization.sh --namespace demo` |
| `test-role-access` | Test the whole role table - sign in as admin, developer, user1 and viewer and compare what each may read with the design. | No | `./test-role-access.sh --namespace demo` |
| `test-public-home` | Test that the public home page and its assets need no sign-in, and that nothing else is served there. | No | `./test-public-home.sh --namespace demo` |
| `test-protected-page` | Test that a protected page is not shown without sign-in - the visitor is redirected to the sign-in instead. | No | `./test-protected-page.sh --namespace demo` |
| `generate-sso-report` | Write one report about single sign-on - Keycloak addresses, issuer, keys, redirects, client credentials and the role table. | No | `./generate-sso-report.sh --namespace demo` |

More: [docs/22-Single-Sign-On.md](../../docs/22-Single-Sign-On.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://www.keycloak.org/securing-apps/oidc-layers>
- <https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html>
- <https://istio.io/latest/docs/tasks/security/authorization/authz-custom/>
- <https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview>
