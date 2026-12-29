# Istio Security

> Let the mesh check who is calling: token checks at the sidecar and rules about who may call what.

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

Istio can check requests before they reach the application. **RequestAuthentication** validates a token (JWT): is it signed by Keycloak, is it still valid? **AuthorizationPolicy** decides: may this caller use this path and method?

## 2. Why it matters

A second lock in front of the application catches mistakes in the application, and blocks unwanted callers early. But it does not replace the application's own checks - and it does not log a person in.

## 3. How it works

RequestAuthentication only **validates** tokens that are present. A request without any token passes it, unless an AuthorizationPolicy demands one. And it never shows a login page: **interactive browser login is done by the application (Spring Security) or by a login proxy, not by RequestAuthentication.**

The chart `istio-security` starts in a safe order: first allow rules for what must work, then deny-by-default. Each step is tested before the next.

## 4. Grocery store analogy

An AuthorizationPolicy is like the rule sheet at a staff door: which badge may do what in this department.

## 5. School analogy

An AuthorizationPolicy is like the rule sheet at the staff room door: who may enter and what they may do.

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

- Istio and applications with sidecars.
- The Keycloak realm (issuer and signing keys must be reachable from istiod).

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Let istiod reach the signing keys: `allow-keycloak-jwks`.
2. Preview the policies: `install-istio-security` with `--dry-run`.
3. Install them, then test at once: `test-jwt-authentication` and `test-authorization-policy`.
4. Read the result: `generate-authorization-report`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `KEYCLOAK_REALM` | `demorealm` | Realm whose tokens are accepted. |
| `KEYCLOAK_HOST` | `keycloak.demo.local` | Public host of Keycloak: part of the issuer in tokens. |
| `KEYCLOAK_NAMESPACE` | `identity` | Where the signing keys are fetched from inside the cluster. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Install the demonstration's security policies with the toolkit's Helm chart, one stage at a time | `./scripts/22-istio-security/install-istio-security.sh --namespace demo --dry-run` | `scripts\22-istio-security\install-istio-security.bat --namespace demo --dry-run` |
| Let istiod download Keycloak's token-signing keys by accepting plain HTTP on Keycloak's port 8080 (a documented exception to STRICT mutual TLS) | `./scripts/22-istio-security/allow-keycloak-jwks.sh --dry-run` | `scripts\22-istio-security\allow-keycloak-jwks.bat --dry-run` |
| Create or update a RequestAuthentication - tell a workload's sidecar how to check bearer tokens (issuer, keys, audience) | `./scripts/22-istio-security/create-request-authentication.sh --namespace demo --name java-api-server --app java-api-server --audience java-api-server --dry-run` | `scripts\22-istio-security\create-request-authentication.bat --namespace demo --name java-api-server --app java-api-server --audience java-api-server --dry-run` |
| Create or update an AuthorizationPolicy from its parts - who (workload or token identity), what (method, path, port) and which token claims | `./scripts/22-istio-security/create-authorization-policy.sh --namespace demo --name api-readers --app java-api-server --principal cluster.local/ns/demo/sa/java-web-client --method GET --path '/api/*' --dry-run` | `scripts\22-istio-security\create-authorization-policy.bat --namespace demo --name api-readers --app java-api-server --principal cluster.local/ns/demo/sa/java-web-client --method GET --path '/api/*' --dry-run` |
| Last stage: refuse every request in the namespace that no ALLOW policy permits | `./scripts/22-istio-security/create-default-deny-policy.sh --namespace demo --dry-run` | `scripts\22-istio-security\create-default-deny-policy.bat --namespace demo --dry-run` |
| Create or update an ALLOW policy for calls from named service accounts (workload identities) | `./scripts/22-istio-security/allow-service-account.sh --namespace demo --name allow-service-account --app java-api-server --service-account java-web-client --service-account java-service-client --dry-run` | `scripts\22-istio-security\allow-service-account.bat --namespace demo --name allow-service-account --app java-api-server --service-account java-web-client --service-account java-service-client --dry-run` |
| Create or update an ALLOW policy for requests whose token carries one of the given roles | `./scripts/22-istio-security/allow-jwt-role.sh --namespace demo --name allow-jwt-role --app java-api-server --role admin --path '/api/admin/*' --dry-run` | `scripts\22-istio-security\allow-jwt-role.bat --namespace demo --name allow-jwt-role --app java-api-server --role admin --path '/api/admin/*' --dry-run` |
| List AuthorizationPolicies with action, workload selector and a summary of their rules | `./scripts/22-istio-security/get-authorization-policies.sh --namespace demo` | `scripts\22-istio-security\get-authorization-policies.bat --namespace demo` |
| List RequestAuthentications with workload selector, issuer, audiences and key address | `./scripts/22-istio-security/get-request-authentication.sh --namespace demo` | `scripts\22-istio-security\get-request-authentication.bat --namespace demo` |
| Test token checking on a Service with three requests - no token, a forged token and (optionally) a real token | `./scripts/22-istio-security/test-jwt-authentication.sh --namespace demo --service java-api-server --path /api/profile` | `scripts\22-istio-security\test-jwt-authentication.bat --namespace demo --service java-api-server --path /api/profile` |
| Send one request from a test pod to a Service and compare the HTTP status with what the policies should produce | `./scripts/22-istio-security/test-authorization-policy.sh --namespace demo --service java-api-server --path /api/hello --expect-status 200` | `scripts\22-istio-security\test-authorization-policy.bat --namespace demo --service java-api-server --path /api/hello --expect-status 200` |
| Write a report of every authentication and authorization object of a namespace (for reviews and audits) | `./scripts/22-istio-security/generate-authorization-report.sh --namespace demo --output markdown --output-file ./reports/authorization-demo.md` | `scripts\22-istio-security\generate-authorization-report.bat --namespace demo --output markdown --output-file .\reports/authorization-demo.md` |

## 11. Explanation of every command

### `install-istio-security`

Install the demonstration's security policies with the toolkit's Helm chart, one stage at a time.

Security is switched on like the locks of a new store: first the staff entrance checks badges (mutual TLS), then hall passes are checked (tokens), then each door gets its own list of who may enter (authorization), and only at the very end is every unlisted door locked (default deny).

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm upgrade --install <release> <root>/helm/istio-security --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/22-istio-security/install-istio-security.sh --namespace demo`

### `allow-keycloak-jwks`

Let istiod download Keycloak's token-signing keys by accepting plain HTTP on Keycloak's port 8080 (a documented exception to STRICT mutual TLS).

istiod is the head office that must look up Keycloak's public keys to check tokens. It has no sidecar, so it cannot show a mesh badge. This script tells Keycloak's door: on this one port, also talk to callers without a badge.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: PeerAuthentication>`
- **Another example:** `./scripts/22-istio-security/allow-keycloak-jwks.sh`

### `create-request-authentication`

Create or update a RequestAuthentication - tell a workload's sidecar how to check bearer tokens (issuer, keys, audience).

A token (JWT) is a hall pass signed by the student ID office (Keycloak). RequestAuthentication teaches the hallway monitor (the sidecar) what a genuine pass looks like: who signed it, and which classroom it is for. A forged or expired pass is refused; a student with NO pass is not stopped by this rule alone.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: RequestAuthentication>`
- **Another example:** `./scripts/22-istio-security/create-request-authentication.sh --namespace demo --name java-api-server --app java-api-server --audience java-api-server`

### `create-authorization-policy`

Create or update an AuthorizationPolicy from its parts - who (workload or token identity), what (method, path, port) and which token claims.

An AuthorizationPolicy is the guest list at one door: WHO is on the list (which workload, which user), and WHAT they may do there (read, write, which rooms). The doorman checks the list for every single request.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: AuthorizationPolicy>`
- **Another example:** `./scripts/22-istio-security/create-authorization-policy.sh --namespace demo --name api-admins --app java-api-server --path '/api/admin/*' --claim roles=admin`

### `create-default-deny-policy`

Last stage: refuse every request in the namespace that no ALLOW policy permits.

Default deny turns 'everyone may enter unless a rule says no' into 'nobody may enter unless a rule says yes'. It is the last lock you close, after you have checked that every person who needs a key has one.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>`
  - `kubectl apply -f <generated manifest: AuthorizationPolicy>`
- **Another example:** `./scripts/22-istio-security/create-default-deny-policy.sh --namespace demo --yes`

### `allow-service-account`

Create or update an ALLOW policy for calls from named service accounts (workload identities).

Every pod runs as a service account; with mutual TLS that account becomes a badge nobody can fake (spiffe://cluster.local/ns/demo/sa/java-web-client). This rule lets only named badges through the door.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: AuthorizationPolicy>`
- **Another example:** `./scripts/22-istio-security/allow-service-account.sh --namespace demo --name allow-service-account --app java-api-server --service-account java-web-client --service-account java-service-client`

### `allow-jwt-role`

Create or update an ALLOW policy for requests whose token carries one of the given roles.

Now the hall pass is not only genuine, it must also say 'teacher'. Roles are written into the token by Keycloak; the door reads them and decides.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl apply -f <generated manifest: AuthorizationPolicy>`
- **Another example:** `./scripts/22-istio-security/allow-jwt-role.sh --namespace demo --name allow-jwt-role --app java-api-server --role admin --path '/api/admin/*'`

### `get-authorization-policies`

List AuthorizationPolicies with action, workload selector and a summary of their rules.

An AuthorizationPolicy is like the rule sheet at a staff door: which badge may do what in this department. This script reads the current authorization policies and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get authorizationpolicies.security.istio.io [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/22-istio-security/get-authorization-policies.sh --all-namespaces --output json`

### `get-request-authentication`

List RequestAuthentications with workload selector, issuer, audiences and key address.

An AuthorizationPolicy is like the rule sheet at a staff door: which badge may do what in this department. This script reads the current authorization policies and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get requestauthentications.security.istio.io [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/22-istio-security/get-request-authentication.sh --all-namespaces --output json`

### `test-jwt-authentication`

Test token checking on a Service with three requests - no token, a forged token and (optionally) a real token.

An AuthorizationPolicy is like the rule sheet at a staff door: which badge may do what in this department. This script runs a controlled experiment against the authorization policies and reports whether the result matches what is expected.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/22-istio-security/test-jwt-authentication.sh --namespace demo --service java-api-server --path /api/profile --token-file ./output/user1.token`

### `test-authorization-policy`

Send one request from a test pod to a Service and compare the HTTP status with what the policies should produce.

This is a test visitor: someone you send to a door on purpose to see whether the guard lets them in. Send one who should get in and one who should not - a lock is only proven by the visitor it stops.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pod <from-pod> -o go-template=<fields>`
- **Another example:** `./scripts/22-istio-security/test-authorization-policy.sh --namespace demo --service java-api-server --path /api/profile --expect-status 403`

### `generate-authorization-report`

Write a report of every authentication and authorization object of a namespace (for reviews and audits).

An AuthorizationPolicy is like the rule sheet at a staff door: which badge may do what in this department. This script collects information about the authorization policies and writes a report you can save or share.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get peerauthentications.security.istio.io -o go-template=<fields>`
  - `kubectl get requestauthentications.security.istio.io -o go-template=<fields>`
  - `kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>`
  - `kubectl get serviceaccounts -o go-template=<fields>`
- **Another example:** `./scripts/22-istio-security/generate-authorization-report.sh --namespace demo --output html --output-file ./reports/authorization-demo.html`

## 12. Expected output

| Script | What you should see |
|---|---|
| `install-istio-security` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `allow-keycloak-jwks` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-request-authentication` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-authorization-policy` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `create-default-deny-policy` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `allow-service-account` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `allow-jwt-role` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-authorization-policies` | A table with one row per item. Columns: NAMESPACE, NAME, ACTION, WORKLOAD, RULES, FROM, TO. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-request-authentication` | A table with one row per item. Columns: NAMESPACE, NAME, WORKLOAD, ISSUER, AUDIENCES, JWKS-URI. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `test-jwt-authentication` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `test-authorization-policy` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `generate-authorization-report` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/22-istio-security/check-authorization-policies.sh --namespace demo` - Check a namespace's authorization set-up for the usual mistakes (rules that can never match, missing token validation, no default deny).
- `./scripts/22-istio-security/test-jwt-authentication.sh --namespace demo --service java-api-server --path /api/profile` - Test token checking on a Service with three requests - no token, a forged token and (optionally) a real token.
- `./scripts/22-istio-security/test-authorization-policy.sh --namespace demo --service java-api-server --path /api/hello --expect-status 200` - Send one request from a test pod to a Service and compare the HTTP status with what the policies should produce.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Thinking RequestAuthentication logs users in. | It only checks tokens. Browser login needs Spring Security (Option A) or a login proxy with external authorization (Option B). |
| Thinking RequestAuthentication alone blocks requests without a token. | It does not. Add an AuthorizationPolicy that requires a request principal. |
| Applying deny-all first. | You lock out health checks and metrics. Add the allow rules first, test, then deny. |
| A wrong issuer or JWKS address. | Every token is rejected. Compare with `check-oidc-issuer`. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| 401 from the mesh. | `diagnose-401` |
| 403 "RBAC: access denied". | `diagnose-403` |
| Tokens are rejected although they look right. | `diagnose-jwt` |
| You do not know which policy applies. | `generate-authorization-report` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Keep the application's own token and role checks: the mesh is a second layer, not the only one.
- Policies are applied in stages with a test after each stage, to prevent lockout.
- APIs must answer 401 or 403 - never redirect a program to an HTML login page.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/22-istio-security/uninstall-istio-security.sh --namespace demo --dry-run` - Remove the demonstration's security policy release (workloads then accept every caller again).

## 18. Official links

- <https://istio.io/latest/docs/concepts/security/>
- <https://istio.io/latest/docs/reference/config/security/request_authentication/>
- <https://istio.io/latest/docs/reference/config/security/authorization-policy/>
- <https://istio.io/latest/docs/tasks/security/authorization/authz-jwt/>

---

Next: [mTLS Explained](18-mTLS-Explained.md) - Back to the [list of guides](README.md).
