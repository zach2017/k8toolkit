# Example 08: PostgreSQL for Keycloak

## What you will learn

How to install a database whose password you never type on a command line, how to check it, and how to back it up.

## Picture it

**In a grocery store:** The store gets a safe for its ledgers. The combination is set once, kept in a sealed envelope (a Secret), and nobody shouts it across the shop.

**In a school:** The school archive: one locked room, a register of who may enter, and a copy of the important files kept elsewhere.

## What you need

- kubectl
- helm
- a default StorageClass

Use a test cluster. The examples create and delete things in the namespace you name; never point them at production.

## The five steps

Run them in order, from this folder. Every step accepts `--profile`, `--namespace`, `--context`, `--dry-run` and `--help`.

| Step | Linux and macOS | Windows |
|---|---|---|
| Check what the example needs | `./01-check-prerequisites.sh --profile kind --namespace demo` | `01-check-prerequisites.bat --profile kind --namespace demo` |
| Set up | `./02-setup.sh --profile kind --namespace demo` | `02-setup.bat --profile kind --namespace demo` |
| Verify | `./03-verify.sh --profile kind --namespace demo` | `03-verify.bat --profile kind --namespace demo` |
| Test | `./04-test.sh --profile kind --namespace demo` | `04-test.bat --profile kind --namespace demo` |
| Clean up | `./05-cleanup.sh --profile kind --namespace demo --yes` | `05-cleanup.bat --profile kind --namespace demo --yes` |

Preview first: add `--dry-run` to the setup and cleanup steps. Scripts that only read run normally in a dry run; scripts that change something show what they would do.

If a step stops, read the message, fix the cause, and continue where it stopped: `./02-setup.sh --from 3`.

## What every step runs

An example is only a list. Each line is one script of the toolkit that you can also run by itself.

### Check what the example needs (`01-check-prerequisites`)

| Script | What it does |
|---|---|
| `check-prerequisites` | Check the required tools, their versions and (optionally) access to the cluster. |
| `check-cluster-access` | Check that the cluster answers, who you are signed in as, and that basic reads work. |
| `get-cluster-storage-info` | Show storage classes, CSI drivers and the state of persistent volumes. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `create-postgresql-secret` | Generate the database passwords and store them as Kubernetes Secrets - for PostgreSQL and (the same application password) for Keycloak. |
| `install-postgresql` | Install PostgreSQL with the toolkit's Helm chart (or upgrade it when it is already installed). |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-postgresql-status` | Show a one-page status of PostgreSQL - workload, pod, storage, version and whether it accepts connections. |
| `check-postgresql-readiness` | Check that PostgreSQL is up and answers SQL, and that the Keycloak database and user exist. |
| `get-postgresql-storage` | Show the storage of PostgreSQL - volume claims, their size and state, and how large each database is. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `check-postgresql-connectivity` | Check from another namespace that the PostgreSQL Service resolves and its port accepts connections. |
| `list-postgresql-databases` | List the databases with owner and size. |
| `get-postgresql-connections` | List the open client connections and compare their number with the server's limit. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `uninstall-postgresql` | Remove the PostgreSQL release. The data volume is kept unless --delete-data is given. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

A StatefulSet "postgresql" with a bound volume; the database answers and lists the keycloak database.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-postgresql` | Diagnose PostgreSQL - pod, volume, Secret, readiness and restarts. |
| `diagnose-pvc` | Diagnose PersistentVolumeClaims of a namespace that stay unbound or cannot be mounted - claims, storage classes, provisioning events and pods that wait for volumes. |
| `get-postgresql-errors` | Collect signs of trouble in PostgreSQL - unready pod, restarts, storage problems and error lines in the log. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/19-Keycloak-Installation.md](../../docs/19-Keycloak-Installation.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
