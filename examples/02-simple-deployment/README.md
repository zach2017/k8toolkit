# Example 02: A first Deployment and Service

## What you will learn

How a Deployment keeps pods running, how a Service gives them one stable address, and how scaling and restarting work.

## Picture it

**In a grocery store:** You open a new till: the store manager (Deployment) makes sure the right number of cashiers (pods) are at work, and the sign "Tills" (Service) points customers to whichever cashier is free.

**In a school:** A class needs a teacher in the room at all times. The school office (Deployment) sends a substitute when one is ill; the room number on the door (Service) never changes.

## What you need

- kubectl
- Docker
- a local cluster (Kind or Docker Desktop)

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
| `check-docker` | Check that Docker is installed and new enough. |
| `check-cluster-access` | Check that the cluster answers, who you are signed in as, and that basic reads work. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `build-java-docker-image` | Build the container image of one application (multi-stage Dockerfile, non-root runtime user). |
| `load-java-image-kind` | Copy the container image of one application into the nodes of a Kind cluster (no registry needed). *(optional step)* |
| `create-namespace` | Create a namespace, optionally with Istio injection and a Pod Security level. |
| `create-deployment` | Create or update a Deployment from command-line options, with safe defaults. |
| `create-clusterip-service` | Create or update an internal (ClusterIP) Service for a set of pods. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-deployment-status` | Show the replica counts, rollout conditions and strategy of one Deployment. |
| `check-deployment-readiness` | Check that a Deployment has readiness probes and that all of its replicas are Ready. |
| `get-service-endpoints` | List the pod addresses behind Services and whether each one is ready. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `scale-deployment` | Set the number of replicas of a Deployment. |
| `get-deployment-replicas` | Show desired, updated, ready and available replica counts of Deployments. |
| `restart-deployment` | Restart every pod of a Deployment one after another (rolling restart). |
| `get-deployment-history` | Show the rollout history (revisions) of one Deployment. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `delete-service` | Delete a Service after confirmation; the pods behind it keep running. |
| `delete-deployment` | Delete a Deployment and its pods after confirmation. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

A Deployment "hello-web" with ready pods and a Service of the same name. The test scales it to two pods and restarts it without downtime.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-deployment` | Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar. |
| `diagnose-pod` | Diagnose one pod - scheduling, containers, exit codes, restarts, readiness and events. |
| `diagnose-image-pull` | Diagnose images that cannot be downloaded - which image, the registry's answer, and the pull credentials. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
