# Example 01: Cluster health

## What you will learn

How to look at a cluster before you touch it: who you are connected to, whether the control plane answers, what is failing right now.

## Picture it

**In a grocery store:** Before the store opens, the manager walks through it: are the lights on, do the tills work, is a freezer beeping? Nothing is moved - the manager only looks.

**In a school:** The head teacher walks the corridors before the first bell: every classroom has a teacher, the heating works, no alarm is ringing.

## What you need

- kubectl
- a kubeconfig that can reach a cluster

Use a test cluster. The examples create and delete things in the namespace you name; never point them at production.

## The five steps

Run them in order, from this folder. Every step accepts `--profile`, `--namespace`, `--context`, `--dry-run` and `--help`.

| Step | Linux and macOS | Windows |
|---|---|---|
| Check what the example needs | `./01-check-prerequisites.sh --profile kind --namespace demo` | `01-check-prerequisites.bat --profile kind --namespace demo` |
| Set up | `./02-setup.sh --profile kind --namespace demo` | `02-setup.bat --profile kind --namespace demo` |
| Verify | `./03-verify.sh --profile kind --namespace demo` | `03-verify.bat --profile kind --namespace demo` |
| Test | `./04-test.sh --profile kind --namespace demo` | `04-test.bat --profile kind --namespace demo` |
| Clean up | `./05-cleanup.sh --profile kind --namespace demo` | `05-cleanup.bat --profile kind --namespace demo` |

Preview first: add `--dry-run` to the setup and cleanup steps. Scripts that only read run normally in a dry run; scripts that change something show what they would do.

If a step stops, read the message, fix the cause, and continue where it stopped: `./02-setup.sh --from 3`.

## What every step runs

An example is only a list. Each line is one script of the toolkit that you can also run by itself.

### Check what the example needs (`01-check-prerequisites`)

| Script | What it does |
|---|---|
| `check-prerequisites` | Check the required tools, their versions and (optionally) access to the cluster. |
| `check-kubeconfig` | Check that a kubeconfig exists, is readable and has a usable current context. |
| `check-cluster-access` | Check that the cluster answers, who you are signed in as, and that basic reads work. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `get-cluster-info` | Show the addresses of the control plane and core services. |
| `get-cluster-version` | Show the kubectl client version and the cluster (server) version. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-cluster-health` | Check the health endpoints of the API server, the nodes and the core add-ons. |
| `get-control-plane-status` | Show what can be seen of the control plane and say clearly when the platform manages it. |
| `check-core-dns` | Check that CoreDNS is running and that its Service has endpoints. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `get-cluster-errors` | List Warning events and containers in an error state across the whole cluster. |
| `get-cluster-warnings` | List Warning events from every namespace, oldest first. |
| `get-cluster-capacity` | List CPU, memory and pod capacity of every node, and what is left for workloads. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `get-deployment-inventory` | Show what this toolkit has installed in the current cluster, and for which demonstration. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

Every step prints a report. Nothing in the cluster is created or changed; "cleanup" only shows that the example left nothing behind.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-cluster` | Diagnose the cluster as a whole - API server, nodes, system pods, DNS, scheduling and recent warnings. |
| `check-cluster-connectivity` | Check the network path from this computer to the API server, step by step. |
| `check-cluster-permissions` | Check which cluster-wide reads your account may perform. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

This example creates nothing in the cluster. `05-cleanup` shows the toolkit's inventory, so you can see that nothing was left behind.

## Read more

- [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
