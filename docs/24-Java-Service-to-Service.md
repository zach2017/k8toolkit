# Java Service-to-Service

> A program without a user gets its own token (Client Credentials) and may do exactly what its service role allows.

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

Sometimes no person is involved: a nightly job, one service calling another. Such a program signs in as itself, with a client id and a client secret, and gets an access token of its own. This is the **Client Credentials** flow.

## 2. Why it matters

Without it, services share one all-powerful password or have no check at all. With it, every service has its own identity, its own limited rights, and a secret that can be rotated without touching the others.

## 3. How it works

`java-service-client` asks Keycloak for a token, keeps it until shortly before it expires, and sends it with every call to `java-api-server`. The API checks the token like any other and looks at the service roles: `service-reader` may read, `service-writer` may also write.

If the API answers 401, the client fetches one fresh token and tries once more. Failed calls are retried a limited number of times with growing pauses - never forever.

## 4. Grocery store analogy

A JWT is like a temporary access badge with your name, your roles and an expiry time printed on it, stamped so it cannot be forged.

## 5. School analogy

A JWT is like a signed permission slip: it says who you are and what you may do, until it expires.

## 6. Architecture diagram

**OAuth Client Credentials (service-to-service)**

```mermaid
sequenceDiagram
  participant S as java-service-client
  participant K as Keycloak
  participant A as java-api-server
  S->>K: POST client_id and client_secret, grant client_credentials
  K-->>S: access token with role service-reader
  S->>A: GET /api/products with Bearer token
  Note over A: checks the token and the role
  A-->>S: 200 with data
  S->>A: POST /api/products with the same token
  A-->>S: 403, the role may not write
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- The realm with the client `java-service-client`, and `java-api-server` deployed.
- Docker to build the image.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Create the client secret as a Kubernetes Secret: `create-keycloak-client-secret` with `--client java-service-client`.
2. Build and deploy: `build-java-docker-image` and `deploy-java-service-client`.
3. Test the sign-in: `test-client-credentials`.
4. Test the limits: `test-service-account-access`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `KEYCLOAK_REALM` | `demorealm` | Realm that issues the token. |
| `KEYCLOAK_NAMESPACE` | `identity` | Where the client Secret is created first. |
| `DEMO_NAMESPACE` | `demo` | Where the Secret is copied for the application. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Generate a client secret and store it as a Kubernetes Secret in the Keycloak namespace and in the application's namespace | `./scripts/26-keycloak-clients/create-keycloak-client-secret.sh --client java-web-client --dry-run` | `scripts\26-keycloak-clients\create-keycloak-client-secret.bat --client java-web-client --dry-run` |
| Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret) | `./scripts/26-keycloak-clients/describe-keycloak-client.sh --client java-web-client` | `scripts\26-keycloak-clients\describe-keycloak-client.bat --client java-web-client` |
| Deploy java-service-client (the program that signs in with client credentials) with the toolkit's Helm chart, or upgrade it to another image tag | `./scripts/30-java-deploy/deploy-java-service-client.sh --namespace demo --tag 1.0.0 --profile kind --dry-run` | `scripts\30-java-deploy\deploy-java-service-client.bat --namespace demo --tag 1.0.0 --profile kind --dry-run` |
| Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call | `./scripts/31-sso/test-client-credentials.sh --namespace demo` | `scripts\31-sso\test-client-credentials.bat --namespace demo` |
| Test what a program may and may not do - the service account reads products, but neither stock nor administration data | `./scripts/31-sso/test-service-account-access.sh --namespace demo` | `scripts\31-sso\test-service-account-access.bat --namespace demo` |
| Fetch a token from Keycloak into a private file - for a program (client credentials) or for a demonstration user (browser-style sign-in) | `./scripts/31-sso/get-access-token.sh --namespace demo --token-file ./output/service.token` | `scripts\31-sso\get-access-token.bat --namespace demo --token-file .\output/service.token` |
| Show what is written in a token (issuer, user, roles, audience, expiry) without printing the token itself | `./scripts/31-sso/decode-jwt.sh --token-file ./output/user1.token` | `scripts\31-sso\decode-jwt.bat --token-file .\output/user1.token` |
| Replace a client's secret with a new random value - in the Kubernetes Secrets and in Keycloak together | `./scripts/26-keycloak-clients/rotate-keycloak-client-secret.sh --client java-web-client --dry-run` | `scripts\26-keycloak-clients\rotate-keycloak-client-secret.bat --client java-web-client --dry-run` |

## 11. Explanation of every command

### `create-keycloak-client-secret`

Generate a client secret and store it as a Kubernetes Secret in the Keycloak namespace and in the application's namespace.

A client secret is the password of an APPLICATION. Two parties must know it: Keycloak and the application. This script makes one, puts a copy into each party's safe (namespace) and shows it to nobody.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret <name> -o name`
  - `kubectl create secret generic <name> --from-literal=client-id=<client> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl patch secret <name> --type=merge --patch-file=<tmp>/client-secret.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/26-keycloak-clients/create-keycloak-client-secret.sh --client java-web-client`

### `describe-keycloak-client`

Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret).

A Keycloak client is like a department that has registered with the identification office so it may ask 'who is this person?'. This script prints the full details of one Keycloak client, including recent events, so you can read its whole story.

- **Kind of operation:** reads only
- **Another example:** `./scripts/26-keycloak-clients/describe-keycloak-client.sh --realm demorealm --client java-api-server`

### `deploy-java-service-client`

Deploy java-service-client (the program that signs in with client credentials) with the toolkit's Helm chart, or upgrade it to another image tag.

The Java applications are like the store's own software for the tills and the stock list: small programs that each do one job. This script installs or updates the application with Helm and waits until it is ready.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm upgrade --install java-service-client <root>/helm/java-application --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/30-java-deploy/deploy-java-service-client.sh --namespace demo --tag 1.0.0 --profile kind`

### `test-client-credentials`

Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call.

The delivery truck shows its own delivery card at the office, gets a day ticket and drives through the goods entrance. This test follows the truck: is the card accepted, is the ticket made out correctly, and does the gate open?

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl get secret <client>-oidc -o name`
- **Another example:** `./scripts/31-sso/test-client-credentials.sh --namespace demo --from-pod tk-mesh-test`

### `test-service-account-access`

Test what a program may and may not do - the service account reads products, but neither stock nor administration data.

Single sign-on is like showing your badge once at the staff entrance and then walking into every department without being asked again. This script runs a controlled experiment against the sign-on flows and reports whether the result matches what is expected.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
  - `kubectl get deployment <client> -o name`
- **Another example:** `./scripts/31-sso/test-service-account-access.sh --namespace demo --output json`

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

### `rotate-keycloak-client-secret`

Replace a client's secret with a new random value - in the Kubernetes Secrets and in Keycloak together.

Rotating is changing the lock while people are inside: the old key stops working at once. Do it in a quiet moment, hand the new key to the application (restart) straight away.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret <name> -o name`
  - `kubectl patch secret <name> --type=merge --patch-file=<tmp>/client-secret.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/26-keycloak-clients/rotate-keycloak-client-secret.sh --client java-web-client --yes`

## 12. Expected output

| Script | What you should see |
|---|---|
| `create-keycloak-client-secret` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `describe-keycloak-client` | The requested information on standard output. Progress and hints go to standard error. |
| `deploy-java-service-client` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `test-client-credentials` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-service-account-access` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-access-token` | The requested information on standard output. Progress and hints go to standard error. |
| `decode-jwt` | The requested information on standard output. Progress and hints go to standard error. |
| `rotate-keycloak-client-secret` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/31-sso/test-client-credentials.sh --namespace demo` - Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call.
- `./scripts/31-sso/test-service-account-access.sh --namespace demo` - Test what a program may and may not do - the service account reads products, but neither stock nor administration data.
- `./scripts/31-sso/check-oidc-audience.sh --namespace demo` - Check that tokens for the API carry its name as audience, and that the API asks for it.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Using a person's account for a service. | People leave and change passwords. Give the service its own client. |
| Giving a service the admin role "to be safe". | Give it the smallest service role that works. |
| Asking for a new token on every call. | Keep the token until it is about to expire; the demonstration client does. |
| Retrying without a limit. | A failing API gets hammered. Limit retries and pause between them. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The token request is refused. | `diagnose-oidc` |
| The API answers 401. | `diagnose-401` |
| The API answers 403. | `diagnose-403` |
| The secrets in Keycloak and Kubernetes differ. | `sync-keycloak-client-secret` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The client secret lives in a Kubernetes Secret and reaches the pod as an environment variable; it is never logged.
- Rotate it on purpose with `rotate-keycloak-client-secret`; an upgrade never does it by accident.
- Mesh mTLS proves which workload calls; the token proves which client it is. Use both.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/30-java-deploy/delete-java-application.sh --namespace demo --name java-mtls-client --dry-run` - Remove one application from the cluster (its Helm release with Deployment, Service and ServiceAccount).
- `./scripts/45-cleanup/cleanup-test-pods.sh --namespace demo --dry-run` - Delete the test pods that the toolkit's network, mesh and token tests created.

## 18. Official links

- <https://www.keycloak.org/docs/latest/server_admin/#_service_accounts>
- <https://docs.spring.io/spring-security/reference/servlet/oauth2/client/authorization-grants.html>
- <https://datatracker.ietf.org/doc/html/rfc6749#section-4.4>
- <https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-clients_server_administration_guide>
- <https://www.keycloak.org/docs/latest/server_admin/#_protocol-mappers>
- <https://datatracker.ietf.org/doc/html/rfc7636>
- <https://datatracker.ietf.org/doc/html/rfc9700>
- <https://helm.sh/docs/helm/helm_upgrade/>
- <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/>
- <https://docs.spring.io/spring-boot/reference/actuator/endpoints.html>

---

Next: [Java mTLS](25-Java-mTLS.md) - Back to the [list of guides](README.md).
