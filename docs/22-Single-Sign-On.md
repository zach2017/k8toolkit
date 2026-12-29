# Single Sign-On

> Sign in once, use several applications, sign out everywhere - the whole browser journey, step by step.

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

Single sign-on (SSO) means: you sign in once at Keycloak, and every application of the realm accepts you without asking for the password again.

## 2. Why it matters

One login page to protect instead of many. One place to switch on a second factor. One sign-out that really ends everything. And users type their password in exactly one place.

## 3. How it works

**The journey in 13 steps.** (1) You open the public home page - no login. (2) You click a link to the web client. (3) The web client sees no session and (4) sends your browser to Keycloak, with a one-time PKCE challenge. (5) Keycloak shows its login page. (6) You sign in. (7) Keycloak sends the browser back with a one-time code. (8) The web client swaps the code for tokens - directly with Keycloak, using its client secret and the PKCE verifier. (9) It starts a session and shows the page. (10) You open the administration: it also sends you to Keycloak, (11) but Keycloak still knows you and sends you straight back - no password. (12) The applications call the API with your access token. (13) You sign out: the application ends its session and tells Keycloak, which ends the single sign-on session for all applications.

**Option A (used by the demonstration):** each application uses Spring Security's OIDC login. **Option B:** a login proxy (OAuth2 Proxy) at the gateway with Istio external authorization logs users in before requests reach the applications. Use B for applications that cannot do OIDC themselves.

**Try it by hand in a browser:** open `https://home.demo.local`, follow the link to the application, sign in as `user1`, open `https://admin.demo.local` (you are refused: no admin role - but not asked for a password), sign out, and open the profile page again: Keycloak asks for the password.

## 4. Grocery store analogy

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again.

## 5. School analogy

Single sign-on is like showing your ID once at the school gate and then entering every classroom without being asked again.

## 6. Architecture diagram

**OpenID Connect login (browser authentication)**

```mermaid
sequenceDiagram
  participant B as Browser
  participant W as java-web-client
  participant K as Keycloak
  B->>W: GET /profile (no session)
  W-->>B: redirect to Keycloak with code_challenge
  B->>K: login page
  K-->>B: form
  B->>K: user name and password
  K-->>B: redirect back with a one-time code
  B->>W: GET /login/oauth2/code/keycloak with the code
  W->>K: exchange the code, send code_verifier and client secret
  K-->>W: ID token, access token, refresh token
  W-->>B: session cookie, then the page
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- Istio with routing, Keycloak with the realm, and Docker to build the applications.
- Host names that resolve on your computer (`configure-demo-hosts`).

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Prepare everything in one go: `run-sso-demo` (with `--dry-run` first). It calls `configure-sso`, builds and deploys the applications and runs the tests.
2. Or step by step: `configure-sso`, then `deploy-java-home`, `deploy-java-api-server`, `deploy-java-web-client`, `deploy-java-admin`.
3. Check the redirect address: `check-oidc-redirect`.
4. Test the journey: `test-public-home`, `test-protected-page`, `test-oidc-login`, `test-sso-login`, `test-sso-logout`.
5. For Option B: `create-oauth2-proxy-secret`, `install-oauth2-proxy`, `configure-external-authorization`, `configure-gateway-authentication`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `HOME_HOST` | `home.demo.local` | Public home page. |
| `APPLICATION_HOST` | `app.demo.local` | Web client; its redirect address is built from it. |
| `ADMIN_HOST` | `admin.demo.local` | Administration. |
| `API_HOST` | `api.demo.local` | API. |
| `KEYCLOAK_HOST` | `keycloak.demo.local` | Keycloak. |
| `KEYCLOAK_REALM` | `demorealm` | Realm. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it) | `./scripts/46-demos/run-sso-demo.sh --namespace demo --profile kind --dry-run` | `scripts\46-demos\run-sso-demo.bat --namespace demo --profile kind --dry-run` |
| Prepare single sign-on for the demonstration applications (Option A) - client secrets, user passwords, realm, and a check | `./scripts/31-sso/configure-sso.sh --namespace demo --dry-run` | `scripts\31-sso\configure-sso.bat --namespace demo --dry-run` |
| Make one sign-in client ready - its secret in Kubernetes and its redirect address in Keycloak | `./scripts/31-sso/configure-oidc-client.sh --namespace demo --client java-web-client --dry-run` | `scripts\31-sso\configure-oidc-client.bat --namespace demo --client java-web-client --dry-run` |
| Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one | `./scripts/31-sso/check-oidc-redirect.sh --namespace demo` | `scripts\31-sso\check-oidc-redirect.bat --namespace demo` |
| Test that the public home page and its assets need no sign-in, and that nothing else is served there | `./scripts/31-sso/test-public-home.sh --namespace demo` | `scripts\31-sso\test-public-home.bat --namespace demo` |
| Test that a protected page is not shown without sign-in - the visitor is redirected to the sign-in instead | `./scripts/31-sso/test-protected-page.sh --namespace demo` | `scripts\31-sso\test-protected-page.bat --namespace demo` |
| Sign one demonstration user in like a browser does and check the tokens Keycloak returns | `./scripts/31-sso/test-oidc-login.sh --namespace demo` | `scripts\31-sso\test-oidc-login.bat --namespace demo` |
| Test the whole sign-in journey - public page, redirect to Keycloak, sign-in, and a call to the API with the user's token | `./scripts/31-sso/test-sso-login.sh --namespace demo` | `scripts\31-sso\test-sso-login.bat --namespace demo` |
| Test that a logout really ends the Keycloak session - afterwards the refresh token is refused | `./scripts/31-sso/test-sso-logout.sh --namespace demo` | `scripts\31-sso\test-sso-logout.bat --namespace demo` |
| Show every clock of a sign-in (session and token lifetimes) and check that they are sensible and that old tokens are refused | `./scripts/31-sso/test-session-expiration.sh --namespace demo` | `scripts\31-sso\test-session-expiration.bat --namespace demo` |
| Write one report about single sign-on - Keycloak addresses, issuer, keys, redirects, client credentials and the role table | `./scripts/31-sso/generate-sso-report.sh --namespace demo` | `scripts\31-sso\generate-sso-report.bat --namespace demo` |
| Install OAuth2 Proxy, the sign-in helper for the gateway (Option B), wired to the Keycloak realm | `./scripts/31-sso/install-oauth2-proxy.sh --dry-run` | `scripts\31-sso\install-oauth2-proxy.bat --dry-run` |

## 11. Explanation of every command

### `run-sso-demo`

Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it).

Now the school opens: every classroom (application) accepts the hall passes of the front office. One pass is enough for all rooms - that is single sign-on.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get statefulset keycloak --namespace=<keycloak_namespace> -o name`
  - `step sso: configure-sso --namespace <ns>`
  - `step build-<_>: build-java-docker-image --name <_> --tag <tag> --build-mode <build-mode>`
  - `step push-<_>: push-java-docker-image --name <_> --tag <tag>`
  - `step load-<_>: load-java-image-kind --name <_> --tag <tag>`
  - `step deploy-java-home: deploy-java-home --namespace <ns> --tag <tag>`
  - ... and 9 more (see `--help`)
- **Another example:** `./scripts/46-demos/run-sso-demo.sh --namespace demo --profile kind`

### `configure-sso`

Prepare single sign-on for the demonstration applications (Option A) - client secrets, user passwords, realm, and a check.

Before a school year starts the front office prints the hall passes, writes the class lists and tells every teacher which pass to accept. This script is that preparation: it creates the secrets the applications share with Keycloak, the passwords of the demonstration users, and the realm with its roles, groups, clients and users.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `step secret-web: create-keycloak-client-secret --client java-web-client --app-namespace <ns>`
  - `step secret-admin: create-keycloak-client-secret --client java-admin --app-namespace <ns>`
  - `step secret-service: create-keycloak-client-secret --client java-service-client --app-namespace <ns>`
  - `step user-passwords: create-keycloak-demo-users-secret`
  - `step realm: install-keycloak-realm --realm <realm>`
  - `step discovery: check-oidc-discovery --namespace <ns> --realm <realm>`
- **Another example:** `./scripts/31-sso/configure-sso.sh --namespace demo`

### `configure-oidc-client`

Make one sign-in client ready - its secret in Kubernetes and its redirect address in Keycloak.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script sets up the sign-on flows so the parts of the platform work together.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `toolkit script: create-keycloak-client-secret --client <client> --app-namespace <ns>`
  - `toolkit script: configure-keycloak-redirect-uri --realm <realm> --client <client> --redirect-uri https://<host>/login/oauth2/code/keycloak --web-origin https://<host> --root-url https://<host>`
- **Another example:** `./scripts/31-sso/configure-oidc-client.sh --namespace demo --client java-web-client`

### `check-oidc-redirect`

Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script inspects the sign-on flows and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/check-oidc-redirect.sh --namespace demo --client java-admin`

### `test-public-home`

Test that the public home page and its assets need no sign-in, and that nothing else is served there.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script runs a controlled experiment against the sign-on flows and reports whether the result matches what is expected.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/test-public-home.sh --namespace demo --output json`

### `test-protected-page`

Test that a protected page is not shown without sign-in - the visitor is redirected to the sign-in instead.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script runs a controlled experiment against the sign-on flows and reports whether the result matches what is expected.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/test-protected-page.sh --namespace demo --service java-admin --path /dashboard`

### `test-oidc-login`

Sign one demonstration user in like a browser does and check the tokens Keycloak returns.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script runs a controlled experiment against the sign-on flows and reports whether the result matches what is expected.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/test-oidc-login.sh --namespace demo --user admin --client java-admin`

### `test-sso-login`

Test the whole sign-in journey - public page, redirect to Keycloak, sign-in, and a call to the API with the user's token.

A new student walks the whole way once: reads the notice board in the hall (public page), knocks at the classroom (protected page), is sent to the front office, signs in there, comes back with a hall pass, and uses the pass in the library next door (the API).

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl get deployment java-home -o name`
- **Another example:** `./scripts/31-sso/test-sso-login.sh --namespace demo --user admin`

### `test-sso-logout`

Test that a logout really ends the Keycloak session - afterwards the refresh token is refused.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script runs a controlled experiment against the sign-on flows and reports whether the result matches what is expected.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/test-sso-logout.sh --namespace demo --user admin --client java-admin --output json`

### `test-session-expiration`

Show every clock of a sign-in (session and token lifetimes) and check that they are sensible and that old tokens are refused.

Three clocks run after you sign in. The classroom forgets you when you sit still too long (application session). The hall pass has a time printed on it (access token). And the front office closes your file at the end of the day (single sign-on session). This script reads all three clocks.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments -o go-template=<fields>`
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/test-session-expiration.sh --namespace demo --output json`

### `generate-sso-report`

Write one report about single sign-on - Keycloak addresses, issuer, keys, redirects, client credentials and the role table.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script collects information about the sign-on flows and writes a report you can save or share.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `toolkit script: check-oidc-discovery --namespace <ns> --realm <realm> --output html --output-file <output-dir>/01-discovery.html`
  - `toolkit script: check-oidc-issuer --namespace <ns> --realm <realm> --output html --output-file <output-dir>/02-issuer.html`
  - `toolkit script: check-jwks --namespace <ns> --realm <realm> --from-pod <from-pod> --output html --output-file <output-dir>/03-keys.html`
  - `toolkit script: check-oidc-redirect --namespace <ns> --realm <realm> --from-pod <from-pod> --output html --output-file <output-dir>/04-redirect.html`
  - `toolkit script: test-api-authentication --namespace <ns> --realm <realm> --from-pod <from-pod> --output html --output-file <output-dir>/05-api-authentication.html`
  - `toolkit script: test-client-credentials --namespace <ns> --realm <realm> --from-pod <from-pod> --output html --output-file <output-dir>/06-client-credentials.html`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/31-sso/generate-sso-report.sh --namespace demo --output-dir ./reports/sso-2026-01 --skip-logins`

### `install-oauth2-proxy`

Install OAuth2 Proxy, the sign-in helper for the gateway (Option B), wired to the Keycloak realm.

Some rooms of the school have no teacher at the door to check passes. So a hall monitor is placed at the main entrance: whoever has no pass is walked to the front office (Keycloak) first. OAuth2 Proxy is that hall monitor.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm upgrade --install <pinned oauth2_proxy chart from config/versions.yaml> --wait --set=extraArgs.oidc-issuer-url=<issuer> --set-string=extraArgs.skip-oidc-discovery=true --set=extraArgs.login-url=<issuer>/protocol/openid-connect/auth --set=extraArgs.redeem-url=<internal>/protocol/openid-connect/token --set=extraArgs.oidc-jwks-url=<internal>/protocol/openid-connect/certs --set=extraArgs.cookie-domain=.<cookie-domain> --set=extraArgs.whitelist-domain=.<cookie-domain>`
- **Another example:** `./scripts/31-sso/install-oauth2-proxy.sh`

## 12. Expected output

| Script | What you should see |
|---|---|
| `run-sso-demo` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `configure-sso` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `configure-oidc-client` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `check-oidc-redirect` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-public-home` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-protected-page` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-oidc-login` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-sso-login` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-sso-logout` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-session-expiration` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `generate-sso-report` | The requested information on standard output. Progress and hints go to standard error. |
| `install-oauth2-proxy` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/31-sso/check-oidc-discovery.sh` - Check the addresses and settings Keycloak publishes for a realm (the OpenID Connect discovery document).
- `./scripts/31-sso/check-oidc-redirect.sh --namespace demo` - Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one.
- `./scripts/31-sso/test-sso-login.sh --namespace demo` - Test the whole sign-in journey - public page, redirect to Keycloak, sign-in, and a call to the API with the user's token.
- `./scripts/31-sso/test-sso-logout.sh --namespace demo` - Test that a logout really ends the Keycloak session - afterwards the refresh token is refused.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Expecting Istio RequestAuthentication to show a login page. | It never does. It validates tokens. Login is done by the application (A) or the login proxy (B). |
| A redirect address that does not match exactly. | Keycloak refuses with "invalid redirect uri". `check-oidc-redirect` compares both sides. |
| Signing out only in the application. | The Keycloak session stays, and the next click signs you in again. The demonstration uses OIDC logout, which ends both. |
| Several replicas with sessions in memory. | A request to another pod has no session: a redirect loop. Use one replica or sticky sessions; the deploy script warns you. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The browser loops between application and Keycloak. | `diagnose-sso` |
| "Invalid redirect uri". | `check-oidc-redirect` |
| Login works, the API says 401. | `diagnose-401` |
| You want a written summary. | `generate-sso-report` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Authorization Code with PKCE is used for every browser login. The password grant is disabled.
- Tokens stay on the server side; the browser only holds a session cookie (HttpOnly, Secure, SameSite).
- Redirect addresses are exact - no wildcards.
- APIs answer 401 or 403 and never redirect to a login page; that also prevents redirect loops.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/45-cleanup/cleanup-demo.sh --namespace demo --demo complete --dry-run` - Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests.

## 18. Official links

- <https://oauth2-proxy.github.io/oauth2-proxy/>
- <https://openid.net/specs/openid-connect-rpinitiated-1_0.html>
- <https://docs.spring.io/spring-security/reference/servlet/oauth2/login/core.html>
- <https://kubernetes.io/docs/concepts/overview/>
- <https://istio.io/latest/docs/setup/getting-started/>
- <https://www.keycloak.org/getting-started/getting-started-kube>
- <https://www.keycloak.org/securing-apps/oidc-layers>
- <https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html>
- <https://istio.io/latest/docs/tasks/security/authorization/authz-custom/>
- <https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview>

---

Next: [Java 25 Spring Boot](23-Java25-Spring-Boot.md) - Back to the [list of guides](README.md).
