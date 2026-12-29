# postgresql

A small, single-instance PostgreSQL for the Keycloak demonstration, built on
the Docker Official Image `postgres`.

**In simple words:** Keycloak needs a place to remember users, clients and
sessions. PostgreSQL is that filing cabinet. This chart sets up one cabinet
with one drawer (a database called `keycloak`) and puts it on a disk that
survives restarts.

> For production, use a managed database (for example Azure Database for
> PostgreSQL) or a PostgreSQL operator. This chart has one instance, no
> replication and no automatic failover. Skip it and point Keycloak at your
> database with `database.host` in `helm/keycloak`.

## What it creates

| Object | Purpose |
|---|---|
| StatefulSet (1 replica) | the database pod, as non-root user 999, read-only root file system |
| PersistentVolumeClaim | the data disk, mounted at `/var/lib/postgresql` (PostgreSQL 18 layout) |
| Service, headless Service | `postgresql.<namespace>.svc:5432`, port name `tcp-postgresql` |
| ConfigMap | first-start script that creates the application role and database |
| ServiceMonitor, NetworkPolicy | optional |

## Passwords

No password is ever written into a values file. The chart reads two keys from
an existing Secret (default name `postgresql-auth`):

| Key | Used for |
|---|---|
| `postgres-password` | the `postgres` superuser |
| `password` | the application user (`keycloak`) |

Create the Secret with random passwords:

```bash
scripts/28-postgresql/create-postgresql-secret.sh
```

The database stores these passwords on its disk the first time it starts.
Changing the Secret later does **not** change them inside the database; use
`scripts/28-postgresql/create-postgresql-user.sh` (it also updates an existing user's password).

## Install

```bash
scripts/28-postgresql/install-postgresql.sh --profile kind
```

## Important values

| Value | Default | Meaning |
|---|---|---|
| `auth.existingSecret` | `postgresql-auth` | Secret with the two password keys |
| `auth.database`, `auth.username` | `keycloak`, `keycloak` | application database and its owner |
| `persistence.size`, `persistence.storageClass` | `2Gi`, cluster default | size and class of the data disk |
| `persistence.retainOnUninstall` | `true` | keep the disk when the release is removed |
| `config` | a few safe settings | extra `postgresql.conf` settings |
| `metrics.enabled` | `false` | add the postgres-exporter sidecar |
| `networkPolicy.enabled` | `false` | only the listed namespaces may connect |

## Service mesh

The pod is labelled `sidecar.istio.io/inject: "false"`: the database is
outside the mesh. Keycloak's sidecar notices that and talks plain TCP to it.
Protect the connection with a NetworkPolicy (`networkPolicy.enabled`) and, for
production, with PostgreSQL's own TLS.

## Data safety

* `helm uninstall` keeps the PersistentVolumeClaim by default.
* Back up before upgrades: `scripts/28-postgresql/backup-postgresql.sh`.
* A major-version upgrade (for example 18 to 19) needs a dump and restore; a
  new image on an old data folder will refuse to start.

## Troubleshooting

| Symptom | Likely cause | Check with |
|---|---|---|
| pod `Pending` | no default StorageClass, or the claim cannot bind | `get-unbound-volumes`, `get-storage-classes` |
| `password authentication failed` | Secret was changed after the first start | `diagnose-postgresql`, `create-postgresql-user` |
| `CreateContainerConfigError` | the Secret `postgresql-auth` does not exist | `check-secret-exists --secret postgresql-auth` |
| pod restarts with OOMKilled | memory limit too low for the workload | `diagnose-oom`, raise `resources.limits.memory` |
