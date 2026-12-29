# Example 10: The demonstration realm

## What you will learn

How realm, roles, groups, clients and users are created from a chart - repeatable, without resetting passwords or client secrets on every run.

## Picture it

**In a grocery store:** The membership rule book: which cards exist (roles), which clubs (groups), which tills accept cards (clients) - written down once and applied the same way every time.

**In a school:** The school rules: year groups, prefects, which doors open with which card. Written in one book, not remembered by each teacher.

## What you need

- Keycloak (example 09)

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
| `get-keycloak-readiness` | Show whether Keycloak has finished starting (the startup health check), asked inside the pod. |
| `check-keycloak-admin-access` | Check that the administration helper inside the Keycloak pod can sign in with the administrator Secret. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `create-keycloak-demo-users-secret` | Generate a random password for each demonstration user and store them in a Kubernetes Secret. |
| `validate-keycloak-realm` | Verify that the demonstration realm is complete - roles, groups, clients, users - and free of unsafe settings. |
| `install-keycloak-realm` | Install the demonstration realm (roles, groups, clients, users, mappers) with the toolkit's Helm chart. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `list-keycloak-realms` | List the realms of this Keycloak with their state and display name. |
| `describe-keycloak-realm` | Show the main settings of a realm - sign-in options, token and session lifetimes, security defences. |
| `list-keycloak-roles` | List the realm roles. |
| `list-keycloak-groups` | List the groups of a realm. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `list-keycloak-clients` | List the clients of a realm with the sign-in flows they may use. |
| `list-keycloak-users` | List the users of a realm. |
| `check-keycloak-discovery` | Check that a realm's OpenID Connect discovery document is served and complete. |
| `check-keycloak-jwks` | Check that a realm publishes its token-signing keys and that workloads inside the cluster can download them. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `uninstall-keycloak-realm` | Remove the realm configuration release. The realm itself, its users and clients stay in Keycloak. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

Realm "demorealm" with the roles admin, developer, user, viewer, service-reader and service-writer, four groups, four clients and four demonstration users.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-keycloak` | Diagnose Keycloak - pods, database, Secrets, health endpoints and its public address. |
| `get-keycloak-events` | List the latest stored sign-in events of a realm (logins, failed logins, token errors). |
| `diagnose-oidc` | Diagnose the OpenID Connect set-up between Keycloak, the mesh and the applications - issuer, keys, policies and client secrets. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/20-Keycloak-Realm-Configuration.md](../../docs/20-Keycloak-Realm-Configuration.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
