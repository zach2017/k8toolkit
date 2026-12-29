# Example 07: Mutual TLS in the mesh

## What you will learn

How sidecars prove who they are to each other, how to switch from PERMISSIVE to STRICT safely, and how to prove that plain text is refused.

## Picture it

**In a grocery store:** Staff show their badge to each other at every stockroom door - both sides. A visitor without a badge does not get in, however polite.

**In a school:** Teachers handing over an exam paper both show their staff card. A stranger in the corridor cannot collect the papers.

## What you need

- Istio (example 05)
- an application with sidecars in the namespace (example 06)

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
| `verify-istiod` | Verify stage 2 - istiod is running, its Service has endpoints and its admission webhooks exist. |
| `check-sidecar-injection` | Check whether a namespace is set up for sidecar injection and whether its pods really have sidecars. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `enable-mtls-permissive` | Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual TLS and plain text). |
| `deploy-mesh-test-pod` | Start a small temporary pod with curl plus an Istio sidecar to test from inside the cluster. |
| `deploy-nonmesh-test-pod` | Start a small temporary pod with curl WITHOUT an Istio sidecar to test from inside the cluster. |
| `enable-mtls-strict` | Set the mutual TLS mode of a namespace to STRICT (accept ONLY mutual TLS). |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-mtls-status` | Show the mutual TLS situation of a namespace - the mode in force, exceptions, sidecar coverage and client-side TLS settings. |
| `get-peer-authentication` | List PeerAuthentication policies with workload selector, mode and port-level exceptions. |
| `verify-mtls` | Verify mutual TLS in a namespace with evidence from configuration, controlled tests and (when available) telemetry. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `test-mtls-success` | Positive test: a caller INSIDE the mesh reaches a Service (the connection that must work). |
| `test-mtls-rejection` | Negative test: a plain-text caller OUTSIDE the mesh must be refused by a STRICT workload. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `enable-mtls-permissive` | Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual TLS and plain text). |
| `cleanup-test-pods` | Delete the test pods that the toolkit's network, mesh and token tests created. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

A call from a pod with a sidecar succeeds; the same call from a pod outside the mesh is refused. An HTTP 200 alone would prove nothing - the pair of results does.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-mtls` | Diagnose mutual TLS problems in a namespace - the mode in force, conflicting rules, and pods outside the mesh. |
| `diagnose-sidecar` | Diagnose the Istio sidecar of one pod - injected or not and why, ready or not, in sync or not. |
| `get-proxy-certificates` | List the certificates of one pod's sidecar with identity, validity and days left. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/18-mTLS-Explained.md](../../docs/18-mTLS-Explained.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
