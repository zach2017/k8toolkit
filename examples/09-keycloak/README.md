# Example 09: Install Keycloak

## What you will learn

How to install the identity provider on top of PostgreSQL and check its health, host name and discovery document.

## Picture it

**In a grocery store:** The customer service desk where membership cards are issued: one desk for the whole store, so no department keeps its own list of customers.

**In a school:** The school office issues every pupil card. Teachers check the card; they do not keep their own lists of who belongs to the school.

## What you need

- PostgreSQL (example 08)
- helm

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
| `check-keycloak-prerequisites` | Check that everything Keycloak needs is in place before installing it (Secrets, database, namespace, gateway). |
| `check-postgresql-readiness` | Check that PostgreSQL is up and answers SQL, and that the Keycloak database and user exist. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `create-keycloak-admin-secret` | Create the Secret with Keycloak's first administrator (user name and a generated or given password). |
| `install-keycloak` | Install Keycloak with the toolkit's Helm chart (or upgrade it when it is already installed). |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-keycloak-status` | Show a one-page status of Keycloak - workload, pods, version, addresses and health. |
| `get-keycloak-health` | Show Keycloak's readiness health check (including the database connection), asked inside the pod. |
| `check-keycloak-database` | Check Keycloak's database connection - Secret, address, reachability from the pod and Keycloak's own health check. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `check-keycloak-hostname` | Check that Keycloak's configured hostname matches the profile and that it is an https address. |
| `check-keycloak-admin-access` | Check that the administration helper inside the Keycloak pod can sign in with the administrator Secret. |
| `get-keycloak-version` | Show the Keycloak version - the image of the workload and what the running server reports. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `uninstall-keycloak` | Remove the Keycloak release. The database, its data and the Secrets are kept. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

Keycloak is ready, connected to PostgreSQL, and answers on its internal address. The administrator password exists only in a Secret.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-keycloak` | Diagnose Keycloak - pods, database, Secrets, health endpoints and its public address. |
| `get-keycloak-errors` | Collect signs of trouble in Keycloak - unready pods, restarts, warning events and known error patterns in the log. |
| `check-keycloak-https` | Check the public HTTPS address of Keycloak from this computer - certificate trust, host name and an answer from the realm. |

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
