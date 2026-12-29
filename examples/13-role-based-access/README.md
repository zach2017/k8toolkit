# Example 13: Roles decide what you may do

## What you will learn

How roles from Keycloak become permissions in the API, and how to prove the whole role table - not just one happy case.

## Picture it

**In a grocery store:** Every employee has a badge, but only pharmacists open the medicine cabinet and only managers open the safe. The till tests every badge against every door.

**In a school:** Pupils, teachers and the caretaker all have a card. The test tries every card on every door and compares the result with the door plan.

## What you need

- single sign-on (example 12)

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
| `check-java-readiness` | Check that every pod of one application is Ready and that its Service has endpoints. |
| `check-keycloak-discovery` | Check that a realm's OpenID Connect discovery document is served and complete. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `deploy-curl-test-pod` | Start a small temporary pod with curl, nc and nslookup to test from inside the cluster. |
| `list-keycloak-roles` | List the realm roles. |
| `list-keycloak-users` | List the users of a realm. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-keycloak-user` | Show one user - account state, groups and roles. |
| `get-keycloak-user` | Show one user - account state, groups and roles. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `test-api-authorization` | Test that the API gives one user exactly the rights of the user's roles - reading, stock, and administration data. |
| `test-role-access` | Test the whole role table - sign in as admin, developer, user1 and viewer and compare what each may read with the design. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `cleanup-test-pods` | Delete the test pods that the toolkit's network, mesh and token tests created. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

viewer may read products but not inventory; user may read both; developer may also create and update; only admin may delete and read the admin status.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-403` | Diagnose an HTTP 403 (Forbidden) answer - the caller is known but not allowed. |
| `diagnose-jwt` | Diagnose a rejected access token - read its claims (without printing the token) and compare them with what the mesh accepts. |
| `describe-keycloak-client` | Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret). |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/21-OAuth2-and-OIDC.md](../../docs/21-OAuth2-and-OIDC.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
