# OAuth2 and OIDC

> Tokens in plain words: who issues them, what is inside, how an API checks them, and what 401 and 403 mean.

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

**OAuth 2** is a way to give a program a limited pass instead of your password. **OpenID Connect (OIDC)** adds a way to tell the program who you are. The pass is a **token**: a small signed text, usually a JWT.

An **access token** is shown to an API. An **ID token** tells the application who signed in. A **refresh token** gets new access tokens.

## 2. Why it matters

Applications never see your password - only Keycloak does. A stolen access token is useless after a few minutes. And an API can check a token by itself, without asking Keycloak on every request.

## 3. How it works

Keycloak signs each token with a private key and publishes the matching public keys (the JWKS). An API checks four things: the signature, the **issuer** (was it my realm?), the **audience** (is it meant for me?) and the expiry time. Then it looks at the roles.

No valid token: **401**. A valid token without the needed role: **403**. An API never answers with a redirect to a login page - a program could not use one.

## 4. Grocery store analogy

A JWT is like a temporary access badge with your name, your roles and an expiry time printed on it, stamped so it cannot be forged.

## 5. School analogy

A JWT is like a signed permission slip: it says who you are and what you may do, until it expires.

## 6. Architecture diagram

**JWT validation**

```mermaid
flowchart TB
  T["Request with Bearer token"] --> S{"Signature made with a Keycloak key?"}
  S -->|"no"| R401["401 Unauthorized"]
  S -->|"yes"| I{"Issuer is the realm?"}
  I -->|"no"| R401
  I -->|"yes"| A{"Audience contains java-api-server?"}
  A -->|"no"| R401
  A -->|"yes"| E{"Not expired?"}
  E -->|"no"| R401
  E -->|"yes"| P{"Role allows this action?"}
  P -->|"no"| R403["403 Forbidden"]
  P -->|"yes"| OK["200 OK"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- The realm and at least the API (`java-api-server`) deployed.
- The test pod in the application namespace.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Look at what Keycloak publishes: `check-oidc-discovery`.
2. Get a token as a program: `get-access-token` (it is written to a private file, never to the screen).
3. Look inside without revealing the signature: `decode-jwt`.
4. Check the three fields that matter: `check-oidc-issuer`, `check-oidc-audience`, `check-jwks`.
5. Test the API: `test-api-authentication` and `test-api-authorization`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `KEYCLOAK_REALM` | `demorealm` | Realm that issues the tokens. |
| `KEYCLOAK_HOST` | `keycloak.demo.local` | Public host: the issuer is `https://HOST/realms/REALM`. |
| `API_HOST` | `api.demo.local` | Public host of the API. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check the addresses and settings Keycloak publishes for a realm (the OpenID Connect discovery document) | `./scripts/31-sso/check-oidc-discovery.sh` | `scripts\31-sso\check-oidc-discovery.bat` |
| Compare the issuer in three places - Keycloak, the applications and the mesh. They must be identical, character by character | `./scripts/31-sso/check-oidc-issuer.sh --namespace demo` | `scripts\31-sso\check-oidc-issuer.bat --namespace demo` |
| Check that tokens for the API carry its name as audience, and that the API asks for it | `./scripts/31-sso/check-oidc-audience.sh --namespace demo` | `scripts\31-sso\check-oidc-audience.bat --namespace demo` |
| Check that Keycloak publishes its signing keys and that the applications and the mesh fetch them from an address they can reach | `./scripts/31-sso/check-jwks.sh --namespace demo` | `scripts\31-sso\check-jwks.bat --namespace demo` |
| Fetch a token from Keycloak into a private file - for a program (client credentials) or for a demonstration user (browser-style sign-in) | `./scripts/31-sso/get-access-token.sh --namespace demo --token-file ./output/service.token` | `scripts\31-sso\get-access-token.bat --namespace demo --token-file .\output/service.token` |
| Show what is written in a token (issuer, user, roles, audience, expiry) without printing the token itself | `./scripts/31-sso/decode-jwt.sh --token-file ./output/user1.token` | `scripts\31-sso\decode-jwt.bat --token-file .\output/user1.token` |
| Test that the API tells callers apart - no token, a forged token, an outdated token and a real token | `./scripts/31-sso/test-api-authentication.sh --namespace demo` | `scripts\31-sso\test-api-authentication.bat --namespace demo` |
| Test that the API gives one user exactly the rights of the user's roles - reading, stock, and administration data | `./scripts/31-sso/test-api-authorization.sh --namespace demo` | `scripts\31-sso\test-api-authorization.bat --namespace demo` |
| Test the whole role table - sign in as admin, developer, user1 and viewer and compare what each may read with the design | `./scripts/31-sso/test-role-access.sh --namespace demo` | `scripts\31-sso\test-role-access.bat --namespace demo` |
| Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call | `./scripts/31-sso/test-client-credentials.sh --namespace demo` | `scripts\31-sso\test-client-credentials.bat --namespace demo` |

## 11. Explanation of every command

### `check-oidc-discovery`

Check the addresses and settings Keycloak publishes for a realm (the OpenID Connect discovery document).

The discovery document is the notice board of the front office: it lists where to sign in, where passes are issued and where the stamp can be checked. Every application reads the same board.

- **Kind of operation:** reads only
- **Another example:** `./scripts/31-sso/check-oidc-discovery.sh --realm demorealm --output json`

### `check-oidc-issuer`

Compare the issuer in three places - Keycloak, the applications and the mesh. They must be identical, character by character.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script inspects the sign-on flows and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments -o go-template=<fields>`
  - `kubectl get customresourcedefinition requestauthentications.security.istio.io -o name`
  - `kubectl get requestauthentications.security.istio.io -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/check-oidc-issuer.sh --namespace demo --output json`

### `check-oidc-audience`

Check that tokens for the API carry its name as audience, and that the API asks for it.

A concert ticket says which hall it is for. A ticket for hall B does not get you into hall A, even though it is genuine. The audience is that line on the token: the API only accepts tokens made out to it.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl get deployments -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/check-oidc-audience.sh --namespace demo --client java-service-client --audience java-api-server --output json`

### `check-jwks`

Check that Keycloak publishes its signing keys and that the applications and the mesh fetch them from an address they can reach.

Every pass carries a stamp. To check a stamp you need a picture of the real one. The JWKS address is where Keycloak hangs up pictures of its stamps (public keys). If an application cannot get there, it cannot tell real passes from forged ones and refuses all.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl get customresourcedefinition requestauthentications.security.istio.io -o name`
  - `kubectl get requestauthentications.security.istio.io -o go-template=<fields>`
  - `kubectl get peerauthentications.security.istio.io --namespace=<kns> -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/check-jwks.sh --namespace demo --from-pod tk-mesh-test --output json`

### `get-access-token`

Fetch a token from Keycloak into a private file - for a program (client credentials) or for a demonstration user (browser-style sign-in).

This script goes to the front office for you and brings back a hall pass in a sealed envelope. It never reads the pass aloud. A program gets its pass by showing its own delivery card; a person gets one by signing in.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o name`
- **Another example:** `./scripts/31-sso/get-access-token.sh --namespace demo --user user1 --token-file ./output/user1.token`

### `decode-jwt`

Show what is written in a token (issuer, user, roles, audience, expiry) without printing the token itself.

A token is a hall pass with three parts: a header, the text of the pass, and a stamp. The text is not secret writing, only packed (base64). This script unpacks the text and reads it to you - who issued the pass, for whom, for which room and until when.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/31-sso/decode-jwt.sh --token-file ./output/service.token --output json`

### `test-api-authentication`

Test that the API tells callers apart - no token, a forged token, an outdated token and a real token.

Authentication answers one question: who are you? The guard is tested with four visitors: one with no badge, one with a badge drawn by hand, one with last year's badge, and one with a real badge. Only the last may be let in - what he may do inside is the next question (authorization).

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl get secret java-service-client-oidc -o name`
- **Another example:** `./scripts/31-sso/test-api-authentication.sh --namespace demo --path /api/inventory`

### `test-api-authorization`

Test that the API gives one user exactly the rights of the user's roles - reading, stock, and administration data.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script runs a controlled experiment against the sign-on flows and reports whether the result matches what is expected.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/31-sso/test-api-authorization.sh --namespace demo --user viewer --expect-inventory 403`

### `test-role-access`

Test the whole role table - sign in as admin, developer, user1 and viewer and compare what each may read with the design.

Four students with four different passes try the same three doors: the classroom, the store room and the staff room. The list on the wall says who may enter where. This test checks every door for every pass against that list.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl get deployment java-admin -o name`
- **Another example:** `./scripts/31-sso/test-role-access.sh --namespace demo --from-pod tk-mesh-test`

### `test-client-credentials`

Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call.

The delivery truck shows its own delivery card at the office, gets a day ticket and drives through the goods entrance. This test follows the truck: is the card accepted, is the ticket made out correctly, and does the gate open?

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl get secret <client>-oidc -o name`
- **Another example:** `./scripts/31-sso/test-client-credentials.sh --namespace demo --from-pod tk-mesh-test`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-oidc-discovery` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-oidc-issuer` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-oidc-audience` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-jwks` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-access-token` | The requested information on standard output. Progress and hints go to standard error. |
| `decode-jwt` | The requested information on standard output. Progress and hints go to standard error. |
| `test-api-authentication` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-api-authorization` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-role-access` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-client-credentials` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/31-sso/check-oidc-issuer.sh --namespace demo` - Compare the issuer in three places - Keycloak, the applications and the mesh. They must be identical, character by character.
- `./scripts/31-sso/check-oidc-audience.sh --namespace demo` - Check that tokens for the API carry its name as audience, and that the API asks for it.
- `./scripts/31-sso/check-jwks.sh --namespace demo` - Check that Keycloak publishes its signing keys and that the applications and the mesh fetch them from an address they can reach.
- `./scripts/31-sso/test-api-authentication.sh --namespace demo` - Test that the API tells callers apart - no token, a forged token, an outdated token and a real token.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Checking only the signature. | A token for another API is also signed correctly. Check issuer **and** audience. |
| Pasting a token into a website to read it. | A token is a key. Decode it locally with `decode-jwt`. |
| Long-lived access tokens. | Keep them short (minutes) and use refresh tokens. |
| Returning a login page from an API. | Programs cannot log in to HTML. Return 401 with a clear error. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The API answers 401. | `diagnose-401` |
| The API answers 403. | `diagnose-403` |
| A token looks right but is rejected. | `diagnose-jwt` |
| Keycloak's addresses seem wrong. | `diagnose-oidc` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Tokens are never printed by the scripts; `get-access-token` writes to a file that only you can read.
- The demonstration uses Authorization Code with PKCE for people and Client Credentials for programs. The password grant is disabled.
- Roles in a token are a claim by Keycloak. The API still decides what each role may do.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/45-cleanup/cleanup-test-pods.sh --namespace demo --dry-run` - Delete the test pods that the toolkit's network, mesh and token tests created.

## 18. Official links

- <https://docs.spring.io/spring-security/reference/servlet/oauth2/resource-server/jwt.html>
- <https://openid.net/specs/openid-connect-core-1_0.html>
- <https://datatracker.ietf.org/doc/html/rfc7636>
- <https://datatracker.ietf.org/doc/html/rfc6749>
- <https://www.keycloak.org/securing-apps/oidc-layers>
- <https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html>
- <https://istio.io/latest/docs/tasks/security/authorization/authz-custom/>
- <https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview>

---

Next: [Single Sign-On](22-Single-Sign-On.md) - Back to the [list of guides](README.md).
