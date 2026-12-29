# Example 22: The complete security demonstration

## What you will learn

Everything together in 36 steps: PostgreSQL, Istio, Keycloak, the realm, five Java applications, single sign-on, roles, service accounts, and optionally mutual TLS, KEDA and monitoring.

## Picture it

**In a grocery store:** Opening day of the whole shopping centre: the building is checked, the guards are hired, the membership desk opens, every shop is stocked, and inspectors walk through with a checklist.

**In a school:** The first day of a new school: rooms, timetable, pupil cards, door plan and fire drill - in the right order, each ticked off.

## What you need

- kubectl
- helm
- Docker
- about 8 GB of free memory in the cluster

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
| `check-available-memory` | Check that this computer has enough free memory for local clusters and Java builds. |
| `get-cluster-capacity` | List CPU, memory and pod capacity of every node, and what is left for workloads. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `run-complete-demo` | Run the complete demonstration in 36 steps - cluster checks, PostgreSQL, Istio, Keycloak, the Java applications, security, and optionally mutual TLS, KEDA and monitoring. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `verify-complete-demo` | Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `deploy-curl-test-pod` | Start a small temporary pod with curl, nc and nslookup to test from inside the cluster. |
| `run-sso-tests` | Test sign-in from end to end - discovery, issuer, keys, public page, protected page, login, single sign-on, logout, session end, API tokens, service accounts. |
| `run-security-tests` | Test the security of an installed demonstration - namespace hardening, policies, token checks at the mesh and at the API. |
| `run-mtls-tests` | Test mutual TLS - in the mesh (sidecars) and in the Java applications (their own certificates). |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `cleanup-test-pods` | Delete the test pods that the toolkit's network, mesh and token tests created. |
| `cleanup-complete-demo` | Remove what the complete demonstration installed - by default only in the demonstration namespace. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

verify-complete-demo reports every part as present and ready; the three test suites end with RESULT: PASS.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-sso` | Diagnose single sign-on end to end - Keycloak, its public address and certificate, the mesh's token rules and the login proxy. |
| `diagnose-istio` | Diagnose the service mesh - control plane, injection, gateways, and whether the proxies have current configuration. |
| `diagnose-keycloak` | Diagnose Keycloak - pods, database, Secrets, health endpoints and its public address. |
| `get-deployment-inventory` | Show what this toolkit has installed in the current cluster, and for which demonstration. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
