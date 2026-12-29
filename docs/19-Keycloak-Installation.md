# Keycloak Installation

> Install the identity provider with its PostgreSQL database - with passwords that are generated, stored as Secrets and never typed.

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

Keycloak is an open-source identity provider. It keeps the users, shows the login page, and issues signed tokens that applications trust. It stores its data in a PostgreSQL database.

## 2. Why it matters

Every application that builds its own login builds its own security holes. With one identity provider, users sign in once, passwords live in one well-guarded place, and applications only check tokens.

## 3. How it works

The toolkit installs PostgreSQL and Keycloak from its own charts in `helm/`. Passwords are created by scripts, stored as Kubernetes Secrets and referenced by the charts - they appear in no values file and on no command line.

Keycloak needs to know its public address (KEYCLOAK_HOST), because that address becomes the **issuer** written into every token.

## 4. Grocery store analogy

Keycloak is like the employee identification office: it checks who you are once and hands out the badges every department trusts.

## 5. School analogy

Keycloak is like the student ID office: it checks who you are once and issues the ID every classroom trusts.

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

- `kubectl`, `helm`, and a storage class for the database volume.
- A host name for Keycloak and, for browsers, the Istio gateway.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Check: `check-keycloak-prerequisites`.
2. Database first: `create-postgresql-secret`, `install-postgresql`, `check-postgresql-readiness`.
3. Then Keycloak: `create-keycloak-admin-secret`, `install-keycloak`.
4. Check it: `get-keycloak-status`, `check-keycloak-database`, `check-keycloak-hostname`.
5. Next comes the realm: see the realm guide.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `KEYCLOAK_NAMESPACE` | `identity` | Namespace of Keycloak. |
| `KEYCLOAK_HOST` | `keycloak.demo.local` | Public host name; becomes part of the issuer. |
| `KEYCLOAK_HTTPS_PORT` | `8443` | Public HTTPS port, if it is not 443. |
| `POSTGRES_NAMESPACE` | `database` | Namespace of PostgreSQL. |
| `POSTGRES_DATABASE` | `keycloak` | Database that Keycloak uses. |
| `KEYCLOAK_WORKLOAD` | `statefulset/keycloak` | Name of the Keycloak workload. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check that everything Keycloak needs is in place before installing it (Secrets, database, namespace, gateway) | `./scripts/24-keycloak/check-keycloak-prerequisites.sh --namespace demo` | `scripts\24-keycloak\check-keycloak-prerequisites.bat --namespace demo` |
| Generate the database passwords and store them as Kubernetes Secrets - for PostgreSQL and (the same application password) for Keycloak | `./scripts/28-postgresql/create-postgresql-secret.sh --dry-run` | `scripts\28-postgresql\create-postgresql-secret.bat --dry-run` |
| Install PostgreSQL with the toolkit's Helm chart (or upgrade it when it is already installed) | `./scripts/28-postgresql/install-postgresql.sh --dry-run` | `scripts\28-postgresql\install-postgresql.bat --dry-run` |
| Check that PostgreSQL is up and answers SQL, and that the Keycloak database and user exist | `./scripts/28-postgresql/check-postgresql-readiness.sh` | `scripts\28-postgresql\check-postgresql-readiness.bat` |
| Create the Secret with Keycloak's first administrator (user name and a generated or given password) | `./scripts/24-keycloak/create-keycloak-admin-secret.sh --dry-run` | `scripts\24-keycloak\create-keycloak-admin-secret.bat --dry-run` |
| Install Keycloak with the toolkit's Helm chart (or upgrade it when it is already installed) | `./scripts/24-keycloak/install-keycloak.sh --dry-run` | `scripts\24-keycloak\install-keycloak.bat --dry-run` |
| Show a one-page status of Keycloak - workload, pods, version, addresses and health | `./scripts/24-keycloak/get-keycloak-status.sh --namespace demo` | `scripts\24-keycloak\get-keycloak-status.bat --namespace demo` |
| Show Keycloak's readiness health check (including the database connection), asked inside the pod | `./scripts/24-keycloak/get-keycloak-health.sh` | `scripts\24-keycloak\get-keycloak-health.bat` |
| Check Keycloak's database connection - Secret, address, reachability from the pod and Keycloak's own health check | `./scripts/24-keycloak/check-keycloak-database.sh` | `scripts\24-keycloak\check-keycloak-database.bat` |
| Check that Keycloak's configured hostname matches the profile and that it is an https address | `./scripts/24-keycloak/check-keycloak-hostname.sh --namespace demo` | `scripts\24-keycloak\check-keycloak-hostname.bat --namespace demo` |
| Check that the administration helper inside the Keycloak pod can sign in with the administrator Secret | `./scripts/24-keycloak/check-keycloak-admin-access.sh --namespace demo` | `scripts\24-keycloak\check-keycloak-admin-access.bat --namespace demo` |
| Forward a local port to Keycloak's HTTP port for a quick look without the gateway (not for signing in) | `./scripts/24-keycloak/port-forward-keycloak.sh` | `scripts\24-keycloak\port-forward-keycloak.bat` |

## 11. Explanation of every command

### `check-keycloak-prerequisites`

Check that everything Keycloak needs is in place before installing it (Secrets, database, namespace, gateway).

Keycloak is like the employee identification office: it checks who you are once and hands out the badges every department trusts. This script inspects the Keycloak servers and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get namespace <ns> -o name`
  - `kubectl get secret keycloak-admin -o name`
  - `kubectl get secret keycloak-db -o name`
  - `kubectl get namespace <ns> -o go-template=<fields>`
  - `kubectl get secret demo-tls --namespace=<istio_gateway_namespace> -o name`
- **Another example:** `./scripts/24-keycloak/check-keycloak-prerequisites.sh --namespace demo --output json`

### `create-postgresql-secret`

Generate the database passwords and store them as Kubernetes Secrets - for PostgreSQL and (the same application password) for Keycloak.

The database and Keycloak must share one secret: the password of the database user. This script rolls it once and puts a copy into each one's safe, plus a separate master password for the database administrator.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get namespace <keycloak-namespace> -o name`
  - `kubectl get secret postgresql-auth -o name`
  - `kubectl create secret generic postgresql-auth --from-literal=username=<username> --from-literal=database=<database> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl patch secret postgresql-auth --type=merge --patch-file=<tmp>/superuser.json (adds --dry-run=server with --dry-run)`
  - `kubectl patch secret postgresql-auth --type=merge --patch-file=<tmp>/app.json (adds --dry-run=server with --dry-run)`
  - `kubectl create secret generic keycloak-db --namespace=<keycloak-namespace> --from-literal=username=<username> --dry-run=client -o yaml | kubectl apply -f -`
  - ... and 1 more (see `--help`)
- **Another example:** `./scripts/28-postgresql/create-postgresql-secret.sh`

### `install-postgresql`

Install PostgreSQL with the toolkit's Helm chart (or upgrade it when it is already installed).

PostgreSQL is the filing cabinet of the ID office. Pods come and go, so the cabinet's drawers are not kept in the pod: they live on a PersistentVolume, a disk that survives restarts.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl create namespace <ns> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl get secret postgresql-auth -o name`
  - `kubectl get namespace <ns> -o go-template=<fields>`
  - `helm upgrade --install <pinned postgresql chart from config/versions.yaml> --wait [--values=<pv>] [--set=persistence.storageClass=<storage-class>] [--set=persistence.size=<storage-size>]`
- **Another example:** `./scripts/28-postgresql/install-postgresql.sh`

### `check-postgresql-readiness`

Check that PostgreSQL is up and answers SQL, and that the Keycloak database and user exist.

PostgreSQL is like the store's permanent ledger: sales and stock records that must never be lost. This script inspects the PostgreSQL databases and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>`
- **Another example:** `./scripts/28-postgresql/check-postgresql-readiness.sh --database keycloak --username keycloak --output json`

### `create-keycloak-admin-secret`

Create the Secret with Keycloak's first administrator (user name and a generated or given password).

This is the master key of the ID office. The script makes a new key, locks it straight into the safe (a Kubernetes Secret) and never shows it. Keycloak takes it from the safe when it starts for the first time.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret <name> -o name`
  - `kubectl create secret generic <name> --from-literal=username=<username> --dry-run=client -o yaml | kubectl apply -f -`
  - `kubectl patch secret <name> --type=merge --patch-file=<tmp>/admin-password.json (adds --dry-run=server with --dry-run)`
- **Another example:** `./scripts/24-keycloak/create-keycloak-admin-secret.sh`

### `install-keycloak`

Install Keycloak with the toolkit's Helm chart (or upgrade it when it is already installed).

Installing Keycloak is opening the ID office: the office (a pod) gets its filing cabinet (the PostgreSQL database), its public counter address (the hostname) and its first clerk (the administrator from the Secret).

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get secret keycloak-admin -o name`
  - `kubectl get secret keycloak-db -o name`
  - `helm upgrade --install <pinned keycloak chart from config/versions.yaml> --wait [--values=<pv>] --set=mode=<mode> --set=hostname.url=https://<host> --set=database.host=postgresql.<postgres_namespace>.svc.<domain> [--set=replicaCount=<replicas>]`
- **Another example:** `./scripts/24-keycloak/install-keycloak.sh`

### `get-keycloak-status`

Show a one-page status of Keycloak - workload, pods, version, addresses and health.

Keycloak is like the employee identification office: it checks who you are once and hands out the badges every department trusts. This script reads the current Keycloak servers and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o name`
  - `kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>`
  - `kubectl get pods --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>`
  - `kubectl get endpointslices.discovery.k8s.io --selector=kubernetes.io/service-name=keycloak -o go-template=<fields>`
  - `kubectl get events -o go-template=<fields>`
- **Another example:** `./scripts/24-keycloak/get-keycloak-status.sh --namespace demo --output json`

### `get-keycloak-health`

Show Keycloak's readiness health check (including the database connection), asked inside the pod.

Readiness answers 'can the office serve the next visitor right now?'. It turns DOWN when the database is gone, and Kubernetes then stops sending traffic to that pod.

- **Kind of operation:** reads only

### `check-keycloak-database`

Check Keycloak's database connection - Secret, address, reachability from the pod and Keycloak's own health check.

Keycloak is like the employee identification office: it checks who you are once and hands out the badges every department trusts. This script inspects the Keycloak servers and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>`
  - `kubectl get secret keycloak-db -o name`
  - `kubectl get secret keycloak-db -o go-template=<fields>`
  - `kubectl logs --selector=app.kubernetes.io/name=keycloak --container=keycloak --tail=2000`
- **Another example:** `./scripts/24-keycloak/check-keycloak-database.sh --output json`

### `check-keycloak-hostname`

Check that Keycloak's configured hostname matches the profile and that it is an https address.

The hostname is the address printed on every ID card the office issues. If the office prints 'Main Street 1' while everyone visits it at 'Station Road 5', the cards look forged.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>`
  - `kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<fields>`
- **Another example:** `./scripts/24-keycloak/check-keycloak-hostname.sh --namespace demo --output json`

### `check-keycloak-admin-access`

Check that the administration helper inside the Keycloak pod can sign in with the administrator Secret.

Keycloak is like the employee identification office: it checks who you are once and hands out the badges every department trusts. This script inspects the Keycloak servers and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>`
- **Another example:** `./scripts/24-keycloak/check-keycloak-admin-access.sh --namespace demo --output json`

### `port-forward-keycloak`

Forward a local port to Keycloak's HTTP port for a quick look without the gateway (not for signing in).

Keycloak is like the employee identification office: it checks who you are once and hands out the badges every department trusts. This script opens a temporary tunnel from this computer to something inside the cluster.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kubectl port-forward --namespace=<ns> --address=<address> service/keycloak <local-port>:8080`
- **Another example:** `./scripts/24-keycloak/port-forward-keycloak.sh --local-port 9080`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-keycloak-prerequisites` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `create-postgresql-secret` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `install-postgresql` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `check-postgresql-readiness` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `create-keycloak-admin-secret` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `install-keycloak` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-keycloak-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-keycloak-health` | The requested information on standard output. Progress and hints go to standard error. |
| `check-keycloak-database` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-keycloak-hostname` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-keycloak-admin-access` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `port-forward-keycloak` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/24-keycloak/get-keycloak-status.sh --namespace demo` - Show a one-page status of Keycloak - workload, pods, version, addresses and health.
- `./scripts/24-keycloak/check-keycloak-database.sh` - Check Keycloak's database connection - Secret, address, reachability from the pod and Keycloak's own health check.
- `./scripts/24-keycloak/check-keycloak-hostname.sh --namespace demo` - Check that Keycloak's configured hostname matches the profile and that it is an https address.
- `./scripts/24-keycloak/check-keycloak-discovery.sh` - Check that a realm's OpenID Connect discovery document is served and complete.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Running Keycloak in development mode for real use. | The chart uses production mode (`start`). Development mode is for a laptop only. |
| A wrong or changing host name. | The issuer in tokens changes with it, and applications reject every token. Fix KEYCLOAK_HOST once. |
| Typing the admin password into a command. | Let `create-keycloak-admin-secret` generate it, or read it from a protected file. |
| Deleting the database volume with the release. | Uninstalling keeps the volume. Deleting it is a separate, confirmed step. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| Keycloak does not become ready. | `diagnose-keycloak` |
| Database errors in the log. | `diagnose-postgresql` |
| Login redirects to a wrong address. | `check-keycloak-hostname` |
| The volume stays Pending. | `diagnose-pvc` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The administration console is not published through the gateway by default. Reach it with `port-forward-keycloak`.
- Passwords exist only in Kubernetes Secrets. Base64 in a Secret is not encryption: restrict who may read Secrets, and encrypt etcd.
- Use HTTPS for the public address; tokens and passwords travel over it.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Uninstalling removes the workloads, not the data volume. Back up first with `backup-keycloak` and `backup-postgresql`.

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/24-keycloak/uninstall-keycloak.sh --dry-run` - Remove the Keycloak release. The database, its data and the Secrets are kept.
- `./scripts/28-postgresql/uninstall-postgresql.sh --dry-run` - Remove the PostgreSQL release. The data volume is kept unless --delete-data is given.

## 18. Official links

- <https://www.keycloak.org/server/configuration-production>
- <https://www.keycloak.org/server/hostname>
- <https://www.keycloak.org/server/reverseproxy>
- <https://www.keycloak.org/observability/health>
- <https://www.postgresql.org/docs/18/index.html>
- <https://hub.docker.com/_/postgres>
- <https://www.keycloak.org/server/db>

---

Next: [Keycloak Realm Configuration](20-Keycloak-Realm-Configuration.md) - Back to the [list of guides](README.md).
