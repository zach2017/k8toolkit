# Backup and Restore

> Save the configuration of a namespace, a release, a realm or a database - check the backup - and restore with a preview first.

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

A backup is a copy you can go back to. The toolkit backs up Kubernetes objects (as manifests), Helm releases, the Keycloak realm and the PostgreSQL database.

## 2. Why it matters

Clusters are rebuilt, namespaces are deleted by mistake, upgrades go wrong. A backup that was never tested is a hope, not a backup. So every backup can be validated, and every restore can be previewed.

## 3. How it works

`backup-namespace` writes each object as a clean manifest (without status and cluster-specific fields) into a new folder with a time stamp, plus a list of checksums. **Secret values are left out** - only their names are noted - unless you ask for them, and then they are encrypted with a passphrase from a protected file.

`restore-namespace` first shows what it would do. Existing objects stop the restore unless you say how to treat them (`--if-exists skip` or `overwrite`).

## 4. Grocery store analogy

A backup is like a photocopy of the store's records kept in another building.

## 5. School analogy

A backup is like a photocopy of the school records kept in another building.

## 6. Architecture diagram

**Backup and restore**

```mermaid
flowchart LR
  NS["Namespace"] -->|"backup-namespace"| B["Backup folder"]
  B --> M["Manifests without status"]
  B --> SN["Secret names (values only when asked, encrypted)"]
  B --> SUM["SHA256 checksums"]
  B -->|"validate-backup"| OK{"Complete and unchanged?"}
  OK -->|"yes"| R["restore-namespace --dry-run, then --yes"]
  OK -->|"no"| STOP["Do not restore"]
  R --> NS2["Namespace (same or new)"]
  R -->|"verify-restore"| V["Compare with the backup"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` with read access (backup) or write access (restore).
- For database backups: the PostgreSQL pod must be reachable.
- A safe place for the backup folder.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Back up: `backup-namespace`.
2. Check it at once: `validate-backup`.
3. Also back up data: `backup-postgresql` and `backup-keycloak-realm`.
4. Practise a restore into another namespace: `restore-namespace` with `--dry-run`, then for real.
5. Compare: `verify-restore`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `DEMO_NAMESPACE` | `demo` | Default namespace to back up. |
| `KEYCLOAK_REALM` | `demorealm` | Realm for realm backups. |
| `POSTGRES_NAMESPACE` | `database` | Namespace of the database. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Back up the configuration of a whole namespace - workloads, Services, ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects | `./scripts/39-backup/backup-namespace.sh --namespace demo` | `scripts\39-backup\backup-namespace.bat --namespace demo` |
| Back up everything that belongs to one application - every object that carries its name label | `./scripts/39-backup/backup-application.sh --namespace demo --name java-api-server` | `scripts\39-backup\backup-application.bat --namespace demo --name java-api-server` |
| Save what is needed to reinstall a Helm release - chart name and version, and the values it was installed with | `./scripts/39-backup/backup-helm-release.sh --namespace demo --release java-api-server` | `scripts\39-backup\backup-helm-release.bat --namespace demo --release java-api-server` |
| Export a Keycloak realm's configuration (settings, clients without secrets, roles, groups) into the backup folder | `./scripts/39-backup/backup-keycloak-realm.sh` | `scripts\39-backup\backup-keycloak-realm.bat` |
| Back up one database into a local file with pg_dump | `./scripts/28-postgresql/backup-postgresql.sh --dry-run` | `scripts\28-postgresql\backup-postgresql.bat --dry-run` |
| Back up the Istio configuration of a namespace (gateways, routes, destination rules, security policies, telemetry) | `./scripts/39-backup/backup-istio-configuration.sh --namespace demo` | `scripts\39-backup\backup-istio-configuration.bat --namespace demo` |
| Check a backup folder - all files present and unchanged (checksums), readable, and what it contains | `./scripts/39-backup/validate-backup.sh --backup-dir ./backups/namespace-demo-20261228T180000Z` | `scripts\39-backup\validate-backup.bat --backup-dir .\backups/namespace-demo-20261228T180000Z` |
| Restore everything in a backup folder into a namespace, in a safe order, after checking for conflicts | `./scripts/40-restore/restore-namespace.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run` | `scripts\40-restore\restore-namespace.bat --namespace demo --backup-dir .\backups/namespace-demo-20261228T180000Z --dry-run` |
| Restore one application from a backup made by backup-application | `./scripts/40-restore/restore-application.sh --namespace demo --backup-dir ./backups/application-java-api-server-demo-20261228T180000Z --dry-run` | `scripts\40-restore\restore-application.bat --namespace demo --backup-dir .\backups/application-java-api-server-demo-20261228T180000Z --dry-run` |
| Bring realm objects (clients, roles, groups, optionally users) from an export file back into an existing realm | `./scripts/40-restore/restore-keycloak-realm.sh --file ./backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --dry-run` | `scripts\40-restore\restore-keycloak-realm.bat --file .\backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --dry-run` |
| Restore one database from a backup file made by backup-postgresql (existing content is replaced) | `./scripts/28-postgresql/restore-postgresql.sh --backup-file ./backups/postgresql/keycloak-20261228T101500Z.dump --dry-run` | `scripts\28-postgresql\restore-postgresql.bat --backup-file .\backups/postgresql/keycloak-20261228T101500Z.dump --dry-run` |
| Compare a namespace with a backup after a restore - is every object there, and are the workloads ready? | `./scripts/40-restore/verify-restore.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z` | `scripts\40-restore\verify-restore.bat --namespace demo --backup-dir .\backups/namespace-demo-20261228T180000Z` |

## 11. Explanation of every command

### `backup-namespace`

Back up the configuration of a whole namespace - workloads, Services, ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects.

A manifest backup is a photo of the shop's floor plan and price list - enough to set the same shop up again, but it does not contain the goods on the shelves (the data).

- **Kind of operation:** reads only
- **Another example:** `./scripts/39-backup/backup-namespace.sh --namespace demo --include-secrets --passphrase-file ./secrets/backup-passphrase.txt`

### `backup-application`

Back up everything that belongs to one application - every object that carries its name label.

A backup is like a photocopy of the store's records kept in another building. This script saves a copy of the backups to files on this computer. It reads from the cluster and does not change it.

- **Kind of operation:** reads only

### `backup-helm-release`

Save what is needed to reinstall a Helm release - chart name and version, and the values it was installed with.

A backup is like a photocopy of the store's records kept in another building. This script saves a copy of the backups to files on this computer. It reads from the cluster and does not change it.

- **Kind of operation:** reads only
- **Another example:** `./scripts/39-backup/backup-helm-release.sh --namespace identity --release keycloak --include-secrets --passphrase-file ./secrets/backup-passphrase.txt`

### `backup-keycloak-realm`

Export a Keycloak realm's configuration (settings, clients without secrets, roles, groups) into the backup folder.

A backup is like a photocopy of the store's records kept in another building. This script saves a copy of the backups to files on this computer. It reads from the cluster and does not change it.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `toolkit script: export-keycloak-realm --namespace <ns> --realm <realm> --output-dir <output-dir>/realm-<realm>-<stamp> [--include-users] [--context=<ctx>]`
- **Another example:** `./scripts/39-backup/backup-keycloak-realm.sh --realm demorealm --include-users`

### `backup-postgresql`

Back up one database into a local file with pg_dump.

A backup is a photocopy of the whole filing cabinet, taken while the office keeps working. It is only worth something if you have tried, at least once, to rebuild a cabinet from it (restore-postgresql into a test database).

- **Kind of operation:** reads only
- **Another example:** `./scripts/28-postgresql/backup-postgresql.sh`

### `backup-istio-configuration`

Back up the Istio configuration of a namespace (gateways, routes, destination rules, security policies, telemetry).

A backup is like a photocopy of the store's records kept in another building. This script saves a copy of the backups to files on this computer. It reads from the cluster and does not change it.

- **Kind of operation:** reads only

### `validate-backup`

Check a backup folder - all files present and unchanged (checksums), readable, and what it contains.

A backup is like a photocopy of the store's records kept in another building. This script checks the backups against the rules before anything is applied.

- **Kind of operation:** reads only
- **Another example:** `./scripts/39-backup/validate-backup.sh --backup-dir ./backups/namespace-demo-20261228T180000Z --output json`

### `restore-namespace`

Restore everything in a backup folder into a namespace, in a safe order, after checking for conflicts.

Restoring is rebuilding the shop from the floor-plan photo: first the walls and the staff list, then the shelves, then the signs. If a shelf already stands where the photo shows one, the builder stops and asks before touching it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **Another example:** `./scripts/40-restore/restore-namespace.sh --namespace demo-copy --backup-dir ./backups/namespace-demo-20261228T180000Z --yes`

### `restore-application`

Restore one application from a backup made by backup-application.

A backup is like a photocopy of the store's records kept in another building. This script puts saved backups back into the cluster. Existing ones can be overwritten, so it asks first.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **Another example:** `./scripts/40-restore/restore-application.sh --namespace demo --backup-dir ./backups/application-java-api-server-demo-20261228T180000Z --if-exists overwrite --yes`

### `restore-keycloak-realm`

Bring realm objects (clients, roles, groups, optionally users) from an export file back into an existing realm.

A backup is like a photocopy of the store's records kept in another building. This script puts saved backups back into the cluster. Existing ones can be overwritten, so it asks first.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `toolkit script: import-keycloak-realm --namespace <ns> --realm <realm> --file <file> --if-exists <if-exists> [--dry-run] [--yes] [--context=<ctx>]`
- **Another example:** `./scripts/40-restore/restore-keycloak-realm.sh --file ./backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --if-exists OVERWRITE --yes`

### `restore-postgresql`

Restore one database from a backup file made by backup-postgresql (existing content is replaced).

PostgreSQL is like the store's permanent ledger: sales and stock records that must never be lost. This script puts saved PostgreSQL databases back into the cluster. Existing ones can be overwritten, so it asks first.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **Another example:** `./scripts/28-postgresql/restore-postgresql.sh --backup-file ./backups/postgresql/keycloak-20261228T101500Z.dump --yes`

### `verify-restore`

Compare a namespace with a backup after a restore - is every object there, and are the workloads ready?

A backup is like a photocopy of the store's records kept in another building. This script proves that the backups really work as intended, using evidence instead of assumptions.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments -o go-template=<fields>`
  - `kubectl get statefulsets -o go-template=<fields>`
- **Another example:** `./scripts/40-restore/verify-restore.sh --namespace demo-copy --backup-dir ./backups/namespace-demo-20261228T180000Z --output json`

## 12. Expected output

| Script | What you should see |
|---|---|
| `backup-namespace` | The requested information on standard output. Progress and hints go to standard error. |
| `backup-application` | The requested information on standard output. Progress and hints go to standard error. |
| `backup-helm-release` | The requested information on standard output. Progress and hints go to standard error. |
| `backup-keycloak-realm` | The requested information on standard output. Progress and hints go to standard error. |
| `backup-postgresql` | The requested information on standard output. Progress and hints go to standard error. |
| `backup-istio-configuration` | The requested information on standard output. Progress and hints go to standard error. |
| `validate-backup` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `restore-namespace` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `restore-application` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `restore-keycloak-realm` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `restore-postgresql` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `verify-restore` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/39-backup/validate-backup.sh --backup-dir ./backups/namespace-demo-20261228T180000Z` - Check a backup folder - all files present and unchanged (checksums), readable, and what it contains.
- `./scripts/40-restore/verify-restore.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z` - Compare a namespace with a backup after a restore - is every object there, and are the workloads ready?

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Backups that were never restored. | Restore into a test namespace regularly. That is the only real test. |
| Keeping backups in the same cluster. | If the cluster is gone, so is the backup. Copy the folder elsewhere. |
| Including Secret values in plain text. | They are excluded by default. If you include them, they are encrypted - keep the passphrase somewhere else. |
| Restoring over running data without a preview. | Always `--dry-run` first. Restoring a database over an existing one asks for confirmation. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A backup fails its check. | `validate-backup` |
| A restore stops with "already exists". | `restore-namespace` |
| The database backup fails. | `diagnose-postgresql` |
| Restored pods do not start. | `diagnose-namespace` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Sensitive values are excluded by default and encrypted when included.
- Backup folders are created with private permissions; reports never contain credentials.
- Restoring over existing data, and deleting volumes, need explicit confirmation.
- Volume snapshots are only offered where the cluster supports them (`get-volume-snapshots`).

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Backups are files in `./backups/` (or the folder you named). Delete old ones by hand, according to your retention rules.

## 18. Official links

- <https://www.keycloak.org/server/importExport>
- <https://www.postgresql.org/docs/current/backup-dump.html>
- <https://kubernetes.io/docs/concepts/cluster-administration/manage-deployment/>
- <https://kubernetes.io/docs/concepts/storage/volume-snapshots/>
- <https://helm.sh/docs/helm/helm_get_values/>
- <https://www.postgresql.org/docs/18/index.html>
- <https://hub.docker.com/_/postgres>
- <https://www.keycloak.org/server/db>
- <https://kubernetes.io/docs/reference/kubectl/generated/kubectl_apply/>

---

Next: [Security Best Practices](32-Security-Best-Practices.md) - Back to the [list of guides](README.md).
