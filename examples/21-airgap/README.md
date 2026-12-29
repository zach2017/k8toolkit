# Example 21: Prepare an air-gapped installation

## What you will learn

How to list, download, checksum and verify everything an installation needs, so that it can be carried into a network without internet access.

## Picture it

**In a grocery store:** Stocking a store on an island: you write the list on the mainland, pack every box, seal it, and check every seal on arrival before a single box is opened.

**In a school:** A school trip to a hut without shops: everything is packed from a list at home, and the list is ticked off again on arrival.

## What you need

- helm
- Docker (for images)
- internet access for the download half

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
| `list-required-tools` | List the command-line tools and versions that must be available inside the restricted network. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `list-required-charts` | List the Helm charts (name, version, repository) that an installation needs. |
| `list-required-images` | List the container images an installation needs - the pinned ones and, with --chart-dir, the images inside downloaded charts. |
| `generate-offline-bundle` | Build a complete offline bundle - charts, image archives, the version list and checksums (run where the internet is reachable). |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `validate-offline-bundle` | Check an offline bundle after transport - every file against its checksum, and that all pinned charts are there. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `check-internal-repositories` | Check that charts and Java libraries come from internal sources - settings, files on disk and reachability. |
| `check-internal-registry` | Check that an internal registry is configured, that the toolkit's own test images point at it, and - optionally - that this computer can pull from it. |
| `install-offline-components` | Check that everything is ready for an offline installation, then show the installation commands in order (the normal install scripts do the work). |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `get-deployment-inventory` | Show what this toolkit has installed in the current cluster, and for which demonstration. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

A folder ./offline-bundle with charts, image archives and checksums that validates. The last three checks tell you which internal settings are still missing.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `validate-offline-bundle` | Check an offline bundle after transport - every file against its checksum, and that all pinned charts are there. |
| `check-internal-registry` | Check that an internal registry is configured, that the toolkit's own test images point at it, and - optionally - that this computer can pull from it. |
| `check-internal-repositories` | Check that charts and Java libraries come from internal sources - settings, files on disk and reachability. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

This example creates nothing in the cluster. `05-cleanup` shows the toolkit's inventory, so you can see that nothing was left behind. The folder it wrote on this computer can be deleted by hand.

## Read more

- [docs/35-Air-Gapped-Installation.md](../../docs/35-Air-Gapped-Installation.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
