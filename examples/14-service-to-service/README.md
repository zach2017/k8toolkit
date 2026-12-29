# Example 14: A program signs in (Client Credentials)

## What you will learn

How a service without a user gets its own token from Keycloak, calls the API with it, and is limited to exactly what its service roles allow.

## Picture it

**In a grocery store:** The delivery driver has no customer card. The driver has a supplier pass: it opens the loading bay and nothing else.

**In a school:** The catering company has its own pass for the kitchen door. It does not open classrooms.

## What you need

- the API of example 11
- the realm (example 10)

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
| `create-keycloak-client-secret` | Generate a client secret and store it as a Kubernetes Secret in the Keycloak namespace and in the application's namespace. |
| `build-java-docker-image` | Build the container image of one application (multi-stage Dockerfile, non-root runtime user). |
| `load-java-image-kind` | Copy the container image of one application into the nodes of a Kind cluster (no registry needed). *(optional step)* |
| `push-java-docker-image` | Push the container image of one application to its registry. *(optional step)* |
| `deploy-java-service-client` | Deploy java-service-client (the program that signs in with client credentials) with the toolkit's Helm chart, or upgrade it to another image tag. |
| `deploy-curl-test-pod` | Start a small temporary pod with curl, nc and nslookup to test from inside the cluster. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `check-java-readiness` | Check that every pod of one application is Ready and that its Service has endpoints. |
| `describe-keycloak-client` | Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret). |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `test-client-credentials` | Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call. |
| `test-service-account-access` | Test what a program may and may not do - the service account reads products, but neither stock nor administration data. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `delete-java-application` | Remove one application from the cluster (its Helm release with Deployment, Service and ServiceAccount). |
| `cleanup-test-pods` | Delete the test pods that the toolkit's network, mesh and token tests created. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

The service gets a token with the role service-reader, reads products through the API, and is refused (403) when it tries to write.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-jwt` | Diagnose a rejected access token - read its claims (without printing the token) and compare them with what the mesh accepts. |
| `diagnose-403` | Diagnose an HTTP 403 (Forbidden) answer - the caller is known but not allowed. |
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

- [docs/24-Java-Service-to-Service.md](../../docs/24-Java-Service-to-Service.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
