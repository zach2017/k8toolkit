# Example 11: A Java API that checks tokens

## What you will learn

How a Spring Boot resource server validates a JWT - signature, issuer, audience, expiry - and answers 401 or 403 instead of redirecting.

## Picture it

**In a grocery store:** The pharmacy counter checks every prescription: is it signed by a real doctor (signature), written for this pharmacy (audience), and still valid (expiry)?

**In a school:** The exam room: the invigilator checks every pass - issued by this school, for this exam, for today. No pass: you stay outside (401). Wrong exam: you may not sit it (403).

## What you need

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
| `check-cluster-access` | Check that the cluster answers, who you are signed in as, and that basic reads work. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `build-java-docker-image` | Build the container image of one application (multi-stage Dockerfile, non-root runtime user). |
| `load-java-image-kind` | Copy the container image of one application into the nodes of a Kind cluster (no registry needed). *(optional step)* |
| `push-java-docker-image` | Push the container image of one application to its registry. *(optional step)* |
| `configure-oidc-resource-server` | Let the service mesh check access tokens for the API in addition to the application (an Istio RequestAuthentication). |
| `deploy-java-api-server` | Deploy java-api-server (the grocery store API) with the toolkit's Helm chart, or upgrade it to another image tag. |
| `deploy-curl-test-pod` | Start a small temporary pod with curl, nc and nslookup to test from inside the cluster. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `check-java-readiness` | Check that every pod of one application is Ready and that its Service has endpoints. |
| `check-oidc-issuer` | Compare the issuer in three places - Keycloak, the applications and the mesh. They must be identical, character by character. |
| `check-jwks` | Check that Keycloak publishes its signing keys and that the applications and the mesh fetch them from an address they can reach. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `test-java-api` | Test java-api-server from inside the cluster - public greeting, refusal without a token and (optionally) calls with a real token. |
| `test-api-authentication` | Test that the API tells callers apart - no token, a forged token, an outdated token and a real token. |
| `check-oidc-audience` | Check that tokens for the API carry its name as audience, and that the API asks for it. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `delete-java-application` | Remove one application from the cluster (its Helm release with Deployment, Service and ServiceAccount). |
| `cleanup-test-pods` | Delete the test pods that the toolkit's network, mesh and token tests created. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

/api/hello answers without a token; /api/profile answers 401 without one, and 401 again for a forged, an expired and a wrong-audience token.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-jwt` | Diagnose a rejected access token - read its claims (without printing the token) and compare them with what the mesh accepts. |
| `diagnose-401` | Diagnose an HTTP 401 (Unauthorized) answer - the caller did not prove who it is. |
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

- [docs/21-OAuth2-and-OIDC.md](../../docs/21-OAuth2-and-OIDC.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
