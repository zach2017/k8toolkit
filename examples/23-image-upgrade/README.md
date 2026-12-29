# Example 23: Upgrade an image without downtime, and go back

## What you will learn

How one list holds the image version of every service, how a new version is started next to the old one and tested before any user reaches it, how Istio moves the requests over step by step - and how to go back.

## Picture it

**In a grocery store:** New till software is tried in one extra checkout lane first. A staff member tests it, then one of ten customers is sent there, then all. If it misbehaves, everybody goes back to the old lanes, which never closed.

**In a school:** A new edition of a textbook is tried in one extra classroom first. If it works, all classes switch. If not, the pupils go back to the rooms with the old books, which were never cleared.

## What you need

- kubectl
- helm
- Istio and the routes (examples 05 and 06)
- java-api-server from example 04 or 11, with two pods
- a second image version 1.0.1 that the cluster can pull: build it (build-java-docker-image) or give the running build a second tag (tag-docker-image), then load-java-image-kind or push-java-docker-image
- a test pod (deploy-curl-test-pod; with STRICT mutual TLS deploy-mesh-test-pod and --from-pod tk-mesh-test)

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
| `list-images` | Show the global image list - every service with its current and previous version, and every image and chart version the platform is pinned to. |
| `compare-images` | Compare the image list with the cluster - does every service run the version the list says? |
| `check-image-upgrade-prerequisites` | Check that a service can be upgraded with two lanes - list entry, running Helm release, Istio, routes, test pod and room for high availability. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `upgrade-image` | Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-image-upgrade-status` | Show where an upgrade stands - the version of each lane, ready pods, the share of requests on every route and the health of the new version. |
| `test-image-candidate` | Test the new version of a service before it gets any requests (step 2 of an upgrade) - pods, restarts, health endpoint and a smoke request. |
| `get-running-images` | List every container image that pods run right now, per workload - in all namespaces, or in one. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `rollback-image-upgrade` | Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished. |
| `upgrade-image` | Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails. |
| `compare-images` | Compare the image list with the cluster - does every service run the version the list says? |
| `list-images` | Show the global image list - every service with its current and previous version, and every image and chart version the platform is pinned to. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `rollback-image-upgrade` | Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

Setup ends with all requests on the new version 1.0.1 while version 1.0.0 still runs. The first test line goes back in seconds; the second upgrades completely, and compare-images says SAME. Cleanup rolls version 1.0.0 out again. The image list then shows 1.0.0 as current and 1.0.1 as previous.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `get-image-upgrade-status` | Show where an upgrade stands - the version of each lane, ready pods, the share of requests on every route and the health of the new version. |
| `diagnose-image-pull` | Diagnose images that cannot be downloaded - which image, the registry's answer, and the pull credentials. |
| `diagnose-503` | Diagnose an HTTP 503 (Service Unavailable) answer - no healthy backend could be reached. |
| `get-virtual-services` | List VirtualServices with hosts, gateways, destinations (with weights) and timeouts. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/46-Image-List-and-Upgrades.md](../../docs/46-Image-List-and-Upgrades.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
