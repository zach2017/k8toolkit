# Example 12: Single sign-on for the browser applications

## What you will learn

The whole browser journey: public home page, redirect to Keycloak, sign-in with PKCE, a second application without a second password, logout everywhere.

## Picture it

**In a grocery store:** You show your membership card once at the entrance desk and get a wristband. Every department accepts the wristband; when you leave, it is cut off - for all departments at once.

**In a school:** You sign in at reception in the morning and get a visitor badge. Every classroom accepts the badge; handing it back at reception ends the visit everywhere.

## What you need

- Istio with routing (examples 05 and 06)
- the realm (example 10)
- Docker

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
| `check-keycloak-discovery` | Check that a realm's OpenID Connect discovery document is served and complete. |
| `verify-istio-gateway` | Verify stage 3 - the ingress gateway pods are ready and the Service has an address. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `run-sso-demo` | Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it). |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `check-oidc-discovery` | Check the addresses and settings Keycloak publishes for a realm (the OpenID Connect discovery document). |
| `check-oidc-redirect` | Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one. |
| `test-public-home` | Test that the public home page and its assets need no sign-in, and that nothing else is served there. |
| `test-protected-page` | Test that a protected page is not shown without sign-in - the visitor is redirected to the sign-in instead. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `test-oidc-login` | Sign one demonstration user in like a browser does and check the tokens Keycloak returns. |
| `test-sso-login` | Test the whole sign-in journey - public page, redirect to Keycloak, sign-in, and a call to the API with the user's token. |
| `test-sso-logout` | Test that a logout really ends the Keycloak session - afterwards the refresh token is refused. |
| `test-session-expiration` | Show every clock of a sign-in (session and token lifetimes) and check that they are sensible and that old tokens are refused. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `cleanup-demo` | Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

The home page is public; a protected page sends a browser to Keycloak; one sign-in opens both applications; logout ends the session in Keycloak and in both applications.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-sso` | Diagnose single sign-on end to end - Keycloak, its public address and certificate, the mesh's token rules and the login proxy. |
| `diagnose-oidc` | Diagnose the OpenID Connect set-up between Keycloak, the mesh and the applications - issuer, keys, policies and client secrets. |
| `check-oidc-redirect` | Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/22-Single-Sign-On.md](../../docs/22-Single-Sign-On.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
