# Example 16: Event-driven autoscaling with KEDA

## What you will learn

How KEDA scales a Deployment from a signal (CPU, a queue, a Prometheus query), down to zero and back, and how to watch it happen.

## Picture it

**In a grocery store:** When the queue at the tills grows, the manager opens more tills; when the store is empty, all but one close. KEDA is the manager watching the queue.

**In a school:** When more pupils sign up for a club, another room and teacher are added. When nobody comes in the holidays, the club pauses.

## What you need

- kubectl
- helm
- optional: the API of example 11 (adds a second scaling rule)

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
| `check-keda-prerequisites` | Check that this cluster and this computer are ready for a self-managed KEDA installation. |
| `detect-keda-installation` | Find out whether KEDA is installed, by whom (Helm or the AKS add-on) and which parts run. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `run-keda-demo` | Install KEDA (or reuse it) and set up two autoscaling demonstrations - an event-driven one with a RabbitMQ queue that scales from zero, and one for java-api-server. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-keda-status` | Show a one-page health summary of KEDA - its three components, the external metrics API and the scaling rules. |
| `get-rabbitmq-status` | Show the state of the demonstration RabbitMQ - pod, image, Service and restarts. |
| `get-scaled-objects` | List ScaledObjects with target, limits, trigger types and their state (ready, active, fallback, paused). |
| `check-keda-scaler` | Check one ScaledObject end to end - target, triggers, the HPA KEDA made, competing autoscalers and recent events. |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `check-scaling-target` | Check that a Deployment is fit to be autoscaled - requests set, healthy, and ruled by exactly one autoscaler. |
| `get-autoscaling-events` | List the events about scaling - decisions of HPAs and KEDA, and replica changes of Deployments. |
| `check-keda-scaler` | Check one ScaledObject end to end - target, triggers, the HPA KEDA made, competing autoscalers and recent events. *(optional step)* |
| `check-keda-metrics` | Check that KEDA's own metrics arrive in Prometheus and show scaler activity and errors. *(optional step)* |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `cleanup-load-tests` | Delete every load test Job that start-load-test created in a namespace. |
| `cleanup-demo` | Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests. |
| `uninstall-rabbitmq` | Remove the demonstration RabbitMQ and its Secrets (all queued messages are lost). |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

KEDA is installed, a small RabbitMQ and the demonstration worker run, and the ScaledObject queue-worker is Ready with 0 to 5 pods. With an empty queue the worker has no pod at all. Messages are never sent by the example: put them into the queue yourself with generate-queue-messages and watch with watch-keda-scaling.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-keda` | Diagnose KEDA autoscaling in a namespace - KEDA's own health, failing triggers, fallbacks and competing autoscalers. |
| `diagnose-hpa` | Diagnose one HorizontalPodAutoscaler - can it read its metrics, may it scale, is it at a limit? |
| `get-keda-errors` | Collect signs of trouble in KEDA - unready components, failing ScaledObjects, warning events and error lines in the operator log. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/26-KEDA-Autoscaling.md](../../docs/26-KEDA-Autoscaling.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
