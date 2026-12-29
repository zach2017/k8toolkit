# 28-postgresql - PostgreSQL (database for Keycloak)

Install and operate the PostgreSQL database that holds Keycloak's data, with
the toolkit's Helm chart (helm/postgresql: the official postgres image, one
StatefulSet, a PersistentVolumeClaim, a dedicated database and user for
Keycloak, non-root, read-only root file system).

It is ONE database pod for a demonstration - no replication, no automatic
fail-over, backups only when you run them. For anything real use a managed
service (Azure Database for PostgreSQL) or an operator, and point Keycloak
at it: an external database needs none of these scripts except
create-postgresql-secret (for the credentials Keycloak uses).

The namespace is NOT part of the service mesh on purpose: the PostgreSQL
wire protocol starts in plain text before it switches to TLS, which a
sidecar cannot upgrade to mutual TLS. Access is limited with a
NetworkPolicy instead (networkPolicy.enabled in the chart).

Administration scripts run psql INSIDE the database pod through its local
socket, so no database password ever travels to or from your computer.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `create-postgresql-secret` | Generate the database passwords and store them as Kubernetes Secrets - for PostgreSQL and (the same application password) for Keycloak. | Yes | `./create-postgresql-secret.sh --dry-run` |
| `rotate-postgresql-password` | Give the application database user a new random password - in both Kubernetes Secrets and in PostgreSQL itself. | Yes | `./rotate-postgresql-password.sh --dry-run` |
| `install-postgresql` | Install PostgreSQL with the toolkit's Helm chart (or upgrade it when it is already installed). | Yes | `./install-postgresql.sh --dry-run` |
| `upgrade-postgresql` | Upgrade the PostgreSQL release to the pinned chart version, keeping the settings in use. | Yes | `./upgrade-postgresql.sh --dry-run` |
| `get-postgresql-status` | Show a one-page status of PostgreSQL - workload, pod, storage, version and whether it accepts connections. | No | `./get-postgresql-status.sh --namespace demo` |
| `get-postgresql-pods` | List the PostgreSQL pods with phase, readiness, restarts, node and age. | No | `./get-postgresql-pods.sh ` |
| `get-postgresql-service` | Show the PostgreSQL Service - address, port and the pod behind it. | No | `./get-postgresql-service.sh --namespace demo` |
| `get-postgresql-logs` | Show the PostgreSQL server log, with the usual filters and with credentials masked. | No | `./get-postgresql-logs.sh --tail 100` |
| `get-postgresql-errors` | Collect signs of trouble in PostgreSQL - unready pod, restarts, storage problems and error lines in the log. | No | `./get-postgresql-errors.sh --namespace demo` |
| `check-postgresql-readiness` | Check that PostgreSQL is up and answers SQL, and that the Keycloak database and user exist. | No | `./check-postgresql-readiness.sh ` |
| `check-postgresql-connectivity` | Check from another namespace that the PostgreSQL Service resolves and its port accepts connections. | No | `./check-postgresql-connectivity.sh ` |
| `list-postgresql-databases` | List the databases with owner and size. | No | `./list-postgresql-databases.sh ` |
| `create-postgresql-database` | Create a database owned by an existing user. | Yes | `./create-postgresql-database.sh --database shop --owner shop --dry-run` |
| `create-postgresql-user` | Create a database user that can log in, with a password from a file, a Kubernetes Secret or a hidden prompt. | Yes | `./create-postgresql-user.sh --username shop --password-file ./secrets/shop-db-password.txt --dry-run` |
| `grant-postgresql-permissions` | Give a user full rights on one database (connect, create objects in the public schema). | Yes | `./grant-postgresql-permissions.sh --database shop --username shop --dry-run` |
| `get-postgresql-connections` | List the open client connections and compare their number with the server's limit. | No | `./get-postgresql-connections.sh ` |
| `get-postgresql-storage` | Show the storage of PostgreSQL - volume claims, their size and state, and how large each database is. | No | `./get-postgresql-storage.sh --namespace demo` |
| `backup-postgresql` | Back up one database into a local file with pg_dump. | No | `./backup-postgresql.sh --dry-run` |
| `restore-postgresql` | Restore one database from a backup file made by backup-postgresql (existing content is replaced). | Yes (asks first) | `./restore-postgresql.sh --backup-file ./backups/postgresql/keycloak-20261228T101500Z.dump --dry-run` |
| `port-forward-postgresql` | Forward a local port to PostgreSQL for a database tool on this computer (debugging only). | No | `./port-forward-postgresql.sh ` |
| `uninstall-postgresql` | Remove the PostgreSQL release. The data volume is kept unless --delete-data is given. | Yes (asks first) | `./uninstall-postgresql.sh --dry-run` |

More: [docs/19-Keycloak-Installation.md](../../docs/19-Keycloak-Installation.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://www.postgresql.org/docs/18/index.html>
- <https://hub.docker.com/_/postgres>
- <https://www.keycloak.org/server/db>
