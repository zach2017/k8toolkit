# Example 15: Mutual TLS between two Java applications

## What you will learn

How two Spring Boot applications prove their identity to each other with their own certificates - and how wrong certificates are refused.

## Picture it

**In a grocery store:** Two branch managers exchange the cash box. Each checks the other's company ID against the head-office list before letting go of the box.

**In a school:** Two schools exchange exam papers by courier. Each side checks the courier's ID and the seal of the other school.

## What you need

- kubectl
- helm
- Docker
- openssl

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
| `check-openssl` | Check that OpenSSL is installed and new enough. |
| `check-cluster-access` | Check that the cluster answers, who you are signed in as, and that basic reads work. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `run-mtls-demo` | Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `check-java-readiness` | Check that every pod of one application is Ready and that its Service has endpoints. |
| `check-java-readiness` | Check that every pod of one application is Ready and that its Service has endpoints. |
| `verify-certificate-expiration` | Check that a certificate does not expire within a given number of days. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `test-java-mtls` | Run the mutual TLS demonstrations of java-mtls-client against java-mtls-server - one call that must work and three that must be refused. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `cleanup-demo` | Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

The trusted client is accepted and named by the server; a call without a client certificate, with an untrusted server and with a wrong host name each fail in the expected way.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-mtls` | Diagnose mutual TLS problems in a namespace - the mode in force, conflicting rules, and pods outside the mesh. |
| `diagnose-certificate` | Diagnose a TLS Secret - readable, valid for a host, not expiring, chain complete - and cert-manager's state for it. |
| `validate-certificate-chain` | Check that a certificate was issued by a given CA and is inside its validity period. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/25-Java-mTLS.md](../../docs/25-Java-mTLS.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
