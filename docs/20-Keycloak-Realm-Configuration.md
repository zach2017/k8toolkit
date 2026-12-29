# Keycloak Realm Configuration

> Create the realm, roles, groups, clients and demonstration users from a chart - the same way every time.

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

A **realm** is one closed world inside Keycloak: its own users, roles, groups and clients. The demonstration realm is called `demorealm`.

## 2. Why it matters

Clicking a realm together by hand cannot be repeated or reviewed. Described in a chart, the realm can be created again in a new cluster, compared with what is running, and changed with a pull request.

## 3. How it works

The chart `keycloak-realm` runs a job that talks to Keycloak's admin interface. It creates what is missing and updates what differs. It does **not** reset passwords of existing users and does **not** rotate client secrets on an upgrade.

Roles: admin, developer, user, viewer, service-reader, service-writer. Groups: administrators, developers, users, viewers. Clients: `java-web-client` and `java-admin` (Authorization Code with PKCE), `java-api-server` (resource server), `java-service-client` (Client Credentials). Users: admin, developer, user1, viewer.

## 4. Grocery store analogy

A realm is like the staff register of one store chain: its own employees, its own roles, its own rules.

## 5. School analogy

A realm is like the enrolment register of one school: its own students, its own roles, its own rules.

## 6. Architecture diagram

**Keycloak authentication**

```mermaid
flowchart TB
  subgraph KC["Keycloak"]
    R["Realm demorealm"]
    R --> RO["Roles: admin, developer, user, viewer, service-reader, service-writer"]
    R --> G["Groups: administrators, developers, users, viewers"]
    R --> CL["Clients: java-web-client, java-admin, java-api-server, java-service-client"]
    R --> US["Users: admin, developer, user1, viewer"]
  end
  PG[("PostgreSQL")] --- KC
  B["Browser"] -->|"signs in"| KC
  SVC["Service"] -->|"client credentials"| KC
  KC -->|"signed tokens"| APP["Applications"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- A running Keycloak and its admin Secret.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Create the demonstration users' passwords: `create-keycloak-demo-users-secret` (generated; never printed).
2. Check the realm description: `validate-keycloak-realm`.
3. Install: `install-keycloak-realm` (with `--dry-run` first).
4. Look at the result: `describe-keycloak-realm`, `list-keycloak-roles`, `list-keycloak-clients`, `list-keycloak-users`.
5. Check what applications will use: `check-keycloak-discovery` and `check-keycloak-jwks`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `KEYCLOAK_REALM` | `demorealm` | Name of the realm. |
| `KEYCLOAK_NAMESPACE` | `identity` | Namespace of Keycloak and of the realm job. |
| `APPLICATION_HOST` | `app.demo.local` | Used for the redirect address of the web client. |
| `ADMIN_HOST` | `admin.demo.local` | Used for the redirect address of the administration. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Generate a random password for each demonstration user and store them in a Kubernetes Secret | `./scripts/27-keycloak-users/create-keycloak-demo-users-secret.sh --dry-run` | `scripts\27-keycloak-users\create-keycloak-demo-users-secret.bat --dry-run` |
| Verify that the demonstration realm is complete - roles, groups, clients, users - and free of unsafe settings | `./scripts/25-keycloak-realms/validate-keycloak-realm.sh` | `scripts\25-keycloak-realms\validate-keycloak-realm.bat` |
| Install the demonstration realm (roles, groups, clients, users, mappers) with the toolkit's Helm chart | `./scripts/25-keycloak-realms/install-keycloak-realm.sh --dry-run` | `scripts\25-keycloak-realms\install-keycloak-realm.bat --dry-run` |
| Run the realm configuration again after changing its values (adds what is missing, updates managed clients) | `./scripts/25-keycloak-realms/upgrade-keycloak-realm.sh --dry-run` | `scripts\25-keycloak-realms\upgrade-keycloak-realm.bat --dry-run` |
| List the realms of this Keycloak with their state and display name | `./scripts/25-keycloak-realms/list-keycloak-realms.sh` | `scripts\25-keycloak-realms\list-keycloak-realms.bat` |
| Show the main settings of a realm - sign-in options, token and session lifetimes, security defences | `./scripts/25-keycloak-realms/describe-keycloak-realm.sh` | `scripts\25-keycloak-realms\describe-keycloak-realm.bat` |
| List the realm roles | `./scripts/25-keycloak-realms/list-keycloak-roles.sh` | `scripts\25-keycloak-realms\list-keycloak-roles.bat` |
| List the groups of a realm | `./scripts/25-keycloak-realms/list-keycloak-groups.sh` | `scripts\25-keycloak-realms\list-keycloak-groups.bat` |
| List the clients of a realm with the sign-in flows they may use | `./scripts/26-keycloak-clients/list-keycloak-clients.sh` | `scripts\26-keycloak-clients\list-keycloak-clients.bat` |
| Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret) | `./scripts/26-keycloak-clients/describe-keycloak-client.sh --client java-web-client` | `scripts\26-keycloak-clients\describe-keycloak-client.bat --client java-web-client` |
| List the users of a realm | `./scripts/27-keycloak-users/list-keycloak-users.sh` | `scripts\27-keycloak-users\list-keycloak-users.bat` |
| Export a realm's configuration to files - settings, clients (without secrets), roles and groups | `./scripts/25-keycloak-realms/export-keycloak-realm.sh` | `scripts\25-keycloak-realms\export-keycloak-realm.bat` |

## 11. Explanation of every command

### `create-keycloak-demo-users-secret`

Generate a random password for each demonstration user and store them in a Kubernetes Secret.

Instead of printing demo passwords in a manual (where they would be the same for everyone, forever), the script rolls dice for each installation and locks the results in the safe.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret <name> -o name`
  - `kubectl create secret generic <name> --from-literal=purpose=demonstration-user-passwords --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl get secret <name> -o go-template=<fields>`
  - `kubectl patch secret <name> --type=merge --patch-file=<tmp>/user-password.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/27-keycloak-users/create-keycloak-demo-users-secret.sh`

### `validate-keycloak-realm`

Verify that the demonstration realm is complete - roles, groups, clients, users - and free of unsafe settings.

A realm is like the staff register of one store chain: its own employees, its own roles, its own rules. This script checks the Keycloak realms against the rules before anything is applied.

- **Kind of operation:** reads only
- **Another example:** `./scripts/25-keycloak-realms/validate-keycloak-realm.sh --realm demorealm --output json`

### `install-keycloak-realm`

Install the demonstration realm (roles, groups, clients, users, mappers) with the toolkit's Helm chart.

The realm is the rule book of the ID office: who works here (users), which badges exist (roles), which departments (groups) and which applications may ask the office for passes (clients). This script hands the office a complete rule book and lets a clerk (the Job) copy in whatever is not there yet.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret keycloak-admin -o name`
  - `kubectl get secret keycloak-demo-users -o name`
  - `kubectl get secret java-web-client-oidc -o name`
  - `helm upgrade --install <release> <root>/helm/keycloak-realm --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/25-keycloak-realms/install-keycloak-realm.sh`

### `upgrade-keycloak-realm`

Run the realm configuration again after changing its values (adds what is missing, updates managed clients).

A realm is like the staff register of one store chain: its own employees, its own roles, its own rules. This script moves the Keycloak realms to the pinned version with Helm.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `helm status <release> --namespace=<ns>`
  - `helm upgrade --install <release> <root>/helm/keycloak-realm --namespace <ns> [--version ] --wait`
- **Another example:** `./scripts/25-keycloak-realms/upgrade-keycloak-realm.sh --values ./my-realm-values.yaml`

### `list-keycloak-realms`

List the realms of this Keycloak with their state and display name.

A realm is one self-contained ID office inside Keycloak, with its own users, roles and applications. 'master' is the office that manages Keycloak itself; applications get their own realm.

- **Kind of operation:** reads only
- **Another example:** `./scripts/25-keycloak-realms/list-keycloak-realms.sh --output json`

### `describe-keycloak-realm`

Show the main settings of a realm - sign-in options, token and session lifetimes, security defences.

A realm is like the staff register of one store chain: its own employees, its own roles, its own rules. This script prints the full details of one Keycloak realm, including recent events, so you can read its whole story.

- **Kind of operation:** reads only
- **Another example:** `./scripts/25-keycloak-realms/describe-keycloak-realm.sh --realm demorealm`

### `list-keycloak-roles`

List the realm roles.

A role is a badge colour: 'admin', 'developer', 'viewer'. Keycloak writes a user's roles into the token, and applications and the mesh decide by them.

- **Kind of operation:** reads only
- **Another example:** `./scripts/25-keycloak-realms/list-keycloak-roles.sh --realm demorealm --output json`

### `list-keycloak-groups`

List the groups of a realm.

A group is a department list: put a person on the list and they get every badge (role) the department has.

- **Kind of operation:** reads only
- **Another example:** `./scripts/25-keycloak-realms/list-keycloak-groups.sh --realm demorealm`

### `list-keycloak-clients`

List the clients of a realm with the sign-in flows they may use.

A Keycloak client is like a department that has registered with the identification office so it may ask 'who is this person?'. This script lists the Keycloak clients that exist right now.

- **Kind of operation:** reads only
- **Another example:** `./scripts/26-keycloak-clients/list-keycloak-clients.sh --realm demorealm --output json`

### `describe-keycloak-client`

Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret).

A Keycloak client is like a department that has registered with the identification office so it may ask 'who is this person?'. This script prints the full details of one Keycloak client, including recent events, so you can read its whole story.

- **Kind of operation:** reads only
- **Another example:** `./scripts/26-keycloak-clients/describe-keycloak-client.sh --realm demorealm --client java-api-server`

### `list-keycloak-users`

List the users of a realm.

A Keycloak user is like one entry in the staff register: a name, a way to prove identity, and the roles that person holds. This script lists the Keycloak users that exist right now.

- **Kind of operation:** reads only
- **Another example:** `./scripts/27-keycloak-users/list-keycloak-users.sh --realm demorealm --output json`

### `export-keycloak-realm`

Export a realm's configuration to files - settings, clients (without secrets), roles and groups.

A realm is like the staff register of one store chain: its own employees, its own roles, its own rules. This script saves a copy of the Keycloak realms to a file.

- **Kind of operation:** reads only
- **Another example:** `./scripts/25-keycloak-realms/export-keycloak-realm.sh --realm demorealm --output-dir ./backups/keycloak-review --include-users`

## 12. Expected output

| Script | What you should see |
|---|---|
| `create-keycloak-demo-users-secret` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `validate-keycloak-realm` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `install-keycloak-realm` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `upgrade-keycloak-realm` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `list-keycloak-realms` | The requested information on standard output. Progress and hints go to standard error. |
| `describe-keycloak-realm` | The requested information on standard output. Progress and hints go to standard error. |
| `list-keycloak-roles` | The requested information on standard output. Progress and hints go to standard error. |
| `list-keycloak-groups` | The requested information on standard output. Progress and hints go to standard error. |
| `list-keycloak-clients` | The requested information on standard output. Progress and hints go to standard error. |
| `describe-keycloak-client` | The requested information on standard output. Progress and hints go to standard error. |
| `list-keycloak-users` | The requested information on standard output. Progress and hints go to standard error. |
| `export-keycloak-realm` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/25-keycloak-realms/validate-keycloak-realm.sh` - Verify that the demonstration realm is complete - roles, groups, clients, users - and free of unsafe settings.
- `./scripts/24-keycloak/check-keycloak-discovery.sh` - Check that a realm's OpenID Connect discovery document is served and complete.
- `./scripts/24-keycloak/check-keycloak-jwks.sh` - Check that a realm publishes its token-signing keys and that workloads inside the cluster can download them.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Wildcard redirect addresses such as `https://*`. | Keycloak would send login codes anywhere. Use the exact address; `configure-keycloak-redirect-uri` does that. |
| Switching on the password grant "to make testing easy". | It teaches applications to handle passwords. It is off; the tests sign in the way a browser does. |
| Real passwords in the realm description. | The description holds no credentials. Passwords come from the Secret `keycloak-demo-users`. |
| Deleting the Helm release and expecting the realm to be gone. | The realm lives in Keycloak's database. Deleting it is a separate script: `delete-keycloak-realm`. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The realm job fails. | `diagnose-keycloak` |
| A client is missing or wrong. | `describe-keycloak-client` |
| A user cannot sign in. | `get-keycloak-user` |
| You want to see what happened. | `get-keycloak-events` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The configuration job uses an admin account from a Secret; give it only the rights it needs where your Keycloak allows that.
- Client secrets are created once and kept; rotate on purpose with `rotate-keycloak-client-secret`.
- The demonstration users are for learning. Remove them before real users arrive.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

`uninstall-keycloak-realm` removes the job and its configuration, not the realm. `delete-keycloak-realm` deletes the realm with all users and asks you to type its name.

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/25-keycloak-realms/uninstall-keycloak-realm.sh --dry-run` - Remove the realm configuration release. The realm itself, its users and clients stay in Keycloak.
- `./scripts/25-keycloak-realms/delete-keycloak-realm.sh --realm shop --dry-run` - Delete a realm with everything in it - users, clients, roles, groups and sessions.

## 18. Official links

- <https://www.keycloak.org/securing-apps/oidc-layers>
- <https://www.keycloak.org/docs/latest/server_admin/>
- <https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-users_server_administration_guide>
- <https://www.keycloak.org/docs/latest/server_admin/#managing-user-sessions>
- <https://www.keycloak.org/docs/latest/server_admin/#admin-cli>
- <https://www.keycloak.org/docs/latest/server_admin/#configuring-realms>
- <https://www.keycloak.org/server/importExport>
- <https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-clients_server_administration_guide>
- <https://www.keycloak.org/docs/latest/server_admin/#_protocol-mappers>
- <https://datatracker.ietf.org/doc/html/rfc7636>

---

Next: [OAuth2 and OIDC](21-OAuth2-and-OIDC.md) - Back to the [list of guides](README.md).
