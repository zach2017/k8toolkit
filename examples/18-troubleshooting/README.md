# Example 18: Find out what is wrong

## What you will learn

How to go from "it does not work" to a cause: the error catalog, the diagnose scripts, and a support bundle without secrets.

## Picture it

**In a grocery store:** A freezer is warm. You do not replace the store: you check the plug, the door, the thermostat - in that order - and write down what you saw.

**In a school:** A pupil is missing from class. You check the register, the sick list and the corridor before you call home.

## What you need

- kubectl
- any namespace with workloads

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
| `check-cluster-access` | Check that the cluster answers, who you are signed in as, and that basic reads work. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `get-namespace-status` | Summarise one namespace (phase, labels, workloads, pods by state and warnings). |
| `get-namespace-errors` | Show the warning events and failing containers of one namespace. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `diagnose-namespace` | Diagnose a namespace - which workloads are unhealthy, and the first evidence why. |
| `diagnose-dns` | Diagnose name resolution in the cluster - CoreDNS, its Service, and a lookup from a test pod. |
| `get-cluster-errors` | List Warning events and containers in an error state across the whole cluster. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `get-namespace-events` | List the events of one namespace, oldest first. |
| `collect-support-bundle` | Collect the reports that someone helping you will ask for - cluster, namespace, errors, events - into one folder, with secrets masked. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `get-deployment-inventory` | Show what this toolkit has installed in the current cluster, and for which demonstration. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

Each diagnosis lists what it confirmed, what are only possible causes, and which script to run next. The support bundle contains no Secret values.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-pod` | Diagnose one pod - scheduling, containers, exit codes, restarts, readiness and events. |
| `diagnose-deployment` | Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar. |
| `diagnose-service` | Diagnose one Service - selector, matching pods, ready endpoints, ports and policies in the way. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

This example creates nothing in the cluster. `05-cleanup` shows the toolkit's inventory, so you can see that nothing was left behind.

## Read more

- [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
