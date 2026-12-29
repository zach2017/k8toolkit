# Example 19: Backup and restore

## What you will learn

How to save the configuration of a namespace without its secrets, check the backup, and restore from it.

## Picture it

**In a grocery store:** Every evening the day's ledgers are copied and the copy leaves the building. The keys to the safe are NOT in that copy.

**In a school:** The register is photocopied every week. The copy proves who was in which class; the exam answers stay in the locked cupboard.

## What you need

- kubectl
- a namespace with workloads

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
| `get-namespace-resources` | List the workloads, services, configuration and storage objects in a namespace. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `backup-namespace` | Back up the configuration of a whole namespace - workloads, Services, ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `validate-backup` | Check a backup folder - all files present and unchanged (checksums), readable, and what it contains. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `restore-namespace` | Restore everything in a backup folder into a namespace, in a safe order, after checking for conflicts. |
| `verify-restore` | Compare a namespace with a backup after a restore - is every object there, and are the workloads ready? |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `get-deployment-inventory` | Show what this toolkit has installed in the current cluster, and for which demonstration. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

A backup folder with manifests and checksums, without Secret values. The restore is only previewed here (--dry-run); the README shows the real restore.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `validate-backup` | Check a backup folder - all files present and unchanged (checksums), readable, and what it contains. |
| `diagnose-namespace` | Diagnose a namespace - which workloads are unhealthy, and the first evidence why. |
| `verify-restore` | Compare a namespace with a backup after a restore - is every object there, and are the workloads ready? |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

This example creates nothing in the cluster. `05-cleanup` shows the toolkit's inventory, so you can see that nothing was left behind. The folder it wrote on this computer can be deleted by hand.

## Read more

- [docs/31-Backup-and-Restore.md](../../docs/31-Backup-and-Restore.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
