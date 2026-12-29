# Disaster Recovery

> What to do when a namespace, a database or a whole cluster is lost - and how to be ready before it happens.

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

Disaster recovery is the plan for the bad day: the cluster is gone, the database is damaged, someone deleted the wrong namespace. The plan says what you rebuild, from what, in which order, and how long it may take.

## 2. Why it matters

On the bad day nobody thinks clearly. A plan that was written down - and practised - turns a crisis into a checklist.

## 3. How it works

Two numbers shape the plan. **How much data may be lost** (the time since the last good backup) and **how long the service may be down** (the time to rebuild). The toolkit gives you the building blocks: everything is installed from charts and pinned versions, so a platform can be rebuilt; data comes back from backups.

The order matters: cluster and mesh first, then the database, then Keycloak with its realm, then the applications, then the checks.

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

- Backups stored **outside** the cluster.
- The toolkit and your profile files in version control.
- A second cluster, or the ability to create one.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Before: take regular backups (`backup-namespace`, `backup-postgresql`, `backup-keycloak-realm`) and check them (`validate-backup`).
2. Practise: restore into a test cluster twice a year and measure the time.
3. On the day: rebuild the platform with `run-complete-demo`-style steps for your own values, or step by step with the install scripts.
4. Restore data: `restore-postgresql`, then `restore-keycloak-realm`, then `restore-namespace`.
5. Check: `verify-restore`, `verify-complete-demo`, `run-sso-tests`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `POSTGRES_NAMESPACE` | `database` | Namespace of the database. |
| `KEYCLOAK_REALM` | `demorealm` | Realm to restore. |
| `DEMO_NAMESPACE` | `demo` | Namespace of the applications. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Back up the configuration of a whole namespace - workloads, Services, ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects | `./scripts/39-backup/backup-namespace.sh --namespace demo` | `scripts\39-backup\backup-namespace.bat --namespace demo` |
| Back up one database into a local file with pg_dump | `./scripts/28-postgresql/backup-postgresql.sh --dry-run` | `scripts\28-postgresql\backup-postgresql.bat --dry-run` |
| Export a Keycloak realm's configuration (settings, clients without secrets, roles, groups) into the backup folder | `./scripts/39-backup/backup-keycloak-realm.sh` | `scripts\39-backup\backup-keycloak-realm.bat` |
| Dump Keycloak's PostgreSQL database into a local file - the complete, restorable state of Keycloak | `./scripts/39-backup/backup-keycloak-database.sh` | `scripts\39-backup\backup-keycloak-database.bat` |
| Take volume snapshots of PersistentVolumeClaims - only when the cluster's storage supports snapshots; otherwise explain what to do instead | `./scripts/39-backup/backup-persistent-data.sh --namespace database --dry-run` | `scripts\39-backup\backup-persistent-data.bat --namespace database --dry-run` |
| Check a backup folder - all files present and unchanged (checksums), readable, and what it contains | `./scripts/39-backup/validate-backup.sh --backup-dir ./backups/namespace-demo-20261228T180000Z` | `scripts\39-backup\validate-backup.bat --backup-dir .\backups/namespace-demo-20261228T180000Z` |
| Restore one database from a backup file made by backup-postgresql (existing content is replaced) | `./scripts/28-postgresql/restore-postgresql.sh --backup-file ./backups/postgresql/keycloak-20261228T101500Z.dump --dry-run` | `scripts\28-postgresql\restore-postgresql.bat --backup-file .\backups/postgresql/keycloak-20261228T101500Z.dump --dry-run` |
| Bring realm objects (clients, roles, groups, optionally users) from an export file back into an existing realm | `./scripts/40-restore/restore-keycloak-realm.sh --file ./backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --dry-run` | `scripts\40-restore\restore-keycloak-realm.bat --file .\backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --dry-run` |
| Restore everything in a backup folder into a namespace, in a safe order, after checking for conflicts | `./scripts/40-restore/restore-namespace.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z --dry-run` | `scripts\40-restore\restore-namespace.bat --namespace demo --backup-dir .\backups/namespace-demo-20261228T180000Z --dry-run` |
| Compare a namespace with a backup after a restore - is every object there, and are the workloads ready? | `./scripts/40-restore/verify-restore.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z` | `scripts\40-restore\verify-restore.bat --namespace demo --backup-dir .\backups/namespace-demo-20261228T180000Z` |
| Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling | `./scripts/46-demos/verify-complete-demo.sh --namespace demo` | `scripts\46-demos\verify-complete-demo.bat --namespace demo` |

## 11. Explanation of every command

### `backup-namespace`

Back up the configuration of a whole namespace - workloads, Services, ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects.

A manifest backup is a photo of the shop's floor plan and price list - enough to set the same shop up again, but it does not contain the goods on the shelves (the data).

- **Kind of operation:** reads only
- **Another example:** `./scripts/39-backup/backup-namespace.sh --namespace demo --include-secrets --passphrase-file ./secrets/backup-passphrase.txt`

### `backup-postgresql`

Back up one database into a local file with pg_dump.

A backup is a photocopy of the whole filing cabinet, taken while the office keeps working. It is only worth something if you have tried, at least once, to rebuild a cabinet from it (restore-postgresql into a test database).

- **Kind of operation:** reads only
- **Another example:** `./scripts/28-postgresql/backup-postgresql.sh`

### `backup-keycloak-realm`

Export a Keycloak realm's configuration (settings, clients without secrets, roles, groups) into the backup folder.

A backup is like a photocopy of the store's records kept in another building. This script saves a copy of the backups to files on this computer. It reads from the cluster and does not change it.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `toolkit script: export-keycloak-realm --namespace <ns> --realm <realm> --output-dir <output-dir>/realm-<realm>-<stamp> [--include-users] [--context=<ctx>]`
- **Another example:** `./scripts/39-backup/backup-keycloak-realm.sh --realm demorealm --include-users`

### `backup-keycloak-database`

Dump Keycloak's PostgreSQL database into a local file - the complete, restorable state of Keycloak.

A backup is like a photocopy of the store's records kept in another building. This script saves a copy of the backups to files on this computer. It reads from the cluster and does not change it.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `toolkit script: backup-postgresql --namespace <ns> --database <database> --output-dir <output-dir> [--context=<ctx>]`
- **Another example:** `./scripts/39-backup/backup-keycloak-database.sh --output-dir /mnt/backups/keycloak`

### `backup-persistent-data`

Take volume snapshots of PersistentVolumeClaims - only when the cluster's storage supports snapshots; otherwise explain what to do instead.

A backup is like a photocopy of the store's records kept in another building. This script saves a copy of the backups to files on this computer. It reads from the cluster and does not change it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `kubectl get persistentvolumeclaims -o go-template=<fields>`
  - `kubectl get persistentvolumeclaim <pvc> -o name`
  - `kubectl get customresourcedefinition volumesnapshots.snapshot.storage.k8s.io -o name`
  - `kubectl get volumesnapshotclasses.snapshot.storage.k8s.io -o go-template=<fields>`
  - `kubectl apply -f <generated manifest: VolumeSnapshot>`
- **Another example:** `./scripts/39-backup/backup-persistent-data.sh --namespace database --pvc data-postgresql-0 --snapshot-class csi-azuredisk-vsc`

### `validate-backup`

Check a backup folder - all files present and unchanged (checksums), readable, and what it contains.

A backup is like a photocopy of the store's records kept in another building. This script checks the backups against the rules before anything is applied.

- **Kind of operation:** reads only
- **Another example:** `./scripts/39-backup/validate-backup.sh --backup-dir ./backups/namespace-demo-20261228T180000Z --output json`

### `restore-postgresql`

Restore one database from a backup file made by backup-postgresql (existing content is replaced).

PostgreSQL is like the store's permanent ledger: sales and stock records that must never be lost. This script puts saved PostgreSQL databases back into the cluster. Existing ones can be overwritten, so it asks first.

- **Kind of operation:** deletes something (asks for `--yes`; preview with `--dry-run`)
- **Another example:** `./scripts/28-postgresql/restore-postgresql.sh --backup-file ./backups/postgresql/keycloak-20261228T101500Z.dump --yes`

### `restore-keycloak-realm`

Bring realm objects (clients, roles, groups, optionally users) from an export file back into an existing realm.

A backup is like a photocopy of the store's records kept in another building. This script puts saved backups back into the cluster. Existing ones can be overwritten, so it asks first.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `toolkit script: import-keycloak-realm --namespace <ns> --realm <realm> --file <file> --if-exists <if-exists> [--dry-run] [--yes] [--context=<ctx>]`
- **Another example:** `./scripts/40-restore/restore-keycloak-realm.sh --file ./backups/keycloak/realm-demorealm-20261228T180000Z/demorealm-realm.json --if-exists OVERWRITE --yes`

### `restore-namespace`

Restore everything in a backup folder into a namespace, in a safe order, after checking for conflicts.

Restoring is rebuilding the shop from the floor-plan photo: first the walls and the staff list, then the shelves, then the signs. If a shelf already stands where the photo shows one, the builder stops and asks before touching it.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **Another example:** `./scripts/40-restore/restore-namespace.sh --namespace demo-copy --backup-dir ./backups/namespace-demo-20261228T180000Z --yes`

### `verify-restore`

Compare a namespace with a backup after a restore - is every object there, and are the workloads ready?

A backup is like a photocopy of the store's records kept in another building. This script proves that the backups really work as intended, using evidence instead of assumptions.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments -o go-template=<fields>`
  - `kubectl get statefulsets -o go-template=<fields>`
- **Another example:** `./scripts/40-restore/verify-restore.sh --namespace demo-copy --backup-dir ./backups/namespace-demo-20261228T180000Z --output json`

### `verify-complete-demo`

Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling.

A demonstration is like a guided tour of the store for new employees: the same steps, in order, with someone explaining. This script proves that the demonstration steps really work as intended, using evidence instead of assumptions.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `toolkit script: check-java-readiness --namespace <ns> --name <_>`
  - `toolkit script: test-java-api --namespace <ns> --from-pod <from-pod>`
  - `toolkit script: test-client-credentials --namespace <ns> --from-pod <from-pod>`
  - `toolkit script: test-sso-login --namespace <ns> --from-pod <from-pod>`
  - `toolkit script: test-role-access --namespace <ns> --from-pod <from-pod>`
  - `kubectl get customresourcedefinition peerauthentications.security.istio.io -o name`
  - ... and 3 more (see `--help`)
- **Another example:** `./scripts/46-demos/verify-complete-demo.sh --namespace demo --from-pod tk-curl-test`

## 12. Expected output

| Script | What you should see |
|---|---|
| `backup-namespace` | The requested information on standard output. Progress and hints go to standard error. |
| `backup-postgresql` | The requested information on standard output. Progress and hints go to standard error. |
| `backup-keycloak-realm` | The requested information on standard output. Progress and hints go to standard error. |
| `backup-keycloak-database` | The requested information on standard output. Progress and hints go to standard error. |
| `backup-persistent-data` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `validate-backup` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `restore-postgresql` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `restore-keycloak-realm` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `restore-namespace` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `verify-restore` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `verify-complete-demo` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/39-backup/validate-backup.sh --backup-dir ./backups/namespace-demo-20261228T180000Z` - Check a backup folder - all files present and unchanged (checksums), readable, and what it contains.
- `./scripts/40-restore/verify-restore.sh --namespace demo --backup-dir ./backups/namespace-demo-20261228T180000Z` - Compare a namespace with a backup after a restore - is every object there, and are the workloads ready?
- `./scripts/46-demos/verify-complete-demo.sh --namespace demo` - Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| No restore was ever tried. | Plan a restore exercise. Write down how long it took. |
| Backups, cluster and passphrase all in one place. | One failure takes all three. Keep them apart. |
| Restoring applications before their database. | They start, find nothing and fail. Data first. |
| A new Keycloak with a new signing key and old tokens. | Old tokens become invalid: users must sign in again. Restore the realm including its keys if sessions must survive. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A restore fails half-way. | `verify-restore` |
| The database does not come up. | `diagnose-postgresql` |
| Sign-in fails after the restore. | `diagnose-oidc` |
| You need to know what is missing. | `verify-complete-demo` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Backups contain the shape of your system and, if you included them, encrypted secrets. Protect them like the system itself.
- After a security incident, do not restore blindly: rotate secrets and certificates (`rotate-secret`, `rotate-certificate`, `rotate-keycloak-client-secret`).
- Restores that overwrite existing data ask for confirmation.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

After an exercise, remove the test cluster or namespace with the cleanup scripts, and delete temporary copies of backups.

## 18. Official links

- <https://learn.microsoft.com/azure/aks/operator-best-practices-multi-region>
- <https://www.postgresql.org/docs/current/backup.html>
- <https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/#backing-up-an-etcd-cluster>
- <https://kubernetes.io/docs/concepts/cluster-administration/manage-deployment/>
- <https://kubernetes.io/docs/concepts/storage/volume-snapshots/>
- <https://helm.sh/docs/helm/helm_get_values/>
- <https://www.postgresql.org/docs/18/index.html>
- <https://hub.docker.com/_/postgres>
- <https://www.keycloak.org/server/db>
- <https://kubernetes.io/docs/reference/kubectl/generated/kubectl_apply/>

---

Next: [Operational Runbook](44-Operational-Runbook.md) - Back to the [list of guides](README.md).
