# Example 03: Services, DNS and network policies

## What you will learn

How pods find each other by name, how to test a connection from inside the cluster, and how a network policy closes doors.

## Picture it

**In a grocery store:** Departments call each other by their internal extension, not by the name of the person on shift. A locked staff door (network policy) only opens for the departments on its list.

**In a school:** Pupils find a room by its number, whoever teaches there today. Some rooms - the chemistry store - only open for certain teachers.

## What you need

- kubectl
- the Deployment of example 02 (or any Service named hello-web)

This example is made for a local cluster (Kind or Docker Desktop), where the image built on your computer can be used directly. On AKS or another remote cluster the image must first be pushed to a registry: see example 20 and `push-java-docker-image`.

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
| `check-core-dns` | Check that CoreDNS is running and that its Service has endpoints. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `deploy-curl-test-pod` | Start a small temporary pod with curl, nc and nslookup to test from inside the cluster. |
| `create-network-policy` | Create or update a NetworkPolicy from a well-known pattern (default deny, allow from a namespace, allow DNS ...). |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-services` | List Services with type, addresses, ports and pod selector. |
| `get-service-dns` | Show the DNS names under which a Service can be reached from inside the cluster. |
| `get-network-policies` | List NetworkPolicies with the pods they select and how many rules they have. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `check-dns-resolution` | Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name). |
| `check-service-connectivity` | Test from inside the cluster that a Service name resolves, its port accepts connections and it answers HTTP. |
| `check-network-policy` | Check which NetworkPolicies exist in a namespace, whether a default-deny is in place and which policies select one pod. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `delete-network-policy` | Delete a NetworkPolicy after confirmation. |
| `cleanup-test-pods` | Delete the test pods that the toolkit's network, mesh and token tests created. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

The test pod resolves "hello-web" and gets an answer from it. The network policy is listed and selects existing pods.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-dns` | Diagnose name resolution in the cluster - CoreDNS, its Service, and a lookup from a test pod. |
| `diagnose-service` | Diagnose one Service - selector, matching pods, ready endpoints, ports and policies in the way. |
| `diagnose-network` | Diagnose why one pod cannot reach a Service - name, endpoints, policies, mutual TLS - with a real request from a test pod. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/14-Kubernetes-Networking.md](../../docs/14-Kubernetes-Networking.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
