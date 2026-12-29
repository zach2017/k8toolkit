# Example 04: A Java 25 Spring Boot application with Helm

## What you will learn

How the toolkit builds a container image, installs it with the Helm chart, and checks health, readiness and logs.

## Picture it

**In a grocery store:** A new department arrives as a ready-made kit (the chart): shelves, signs and opening hours are all in the box. You only say which goods (the image) go on the shelves.

**In a school:** A new class starts from the school template: timetable, room, register. Only the names on the register are different.

## What you need

- kubectl
- helm
- Docker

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
| `run-basic-demo` | Run the smallest demonstration - check the cluster, create the namespace and deploy the public home page. |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-java-application-status` | Show whether one application is deployed and healthy - release, image, pods, restarts and recent problems. |
| `check-java-readiness` | Check that every pod of one application is Ready and that its Service has endpoints. |
| `check-java-health` | Ask one application whether it is alive and ready (Spring Boot health endpoints on the management port). |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `get-java-application-logs` | Show the logs of one application (all its pods), with passwords and tokens masked. |
| `get-java-application-errors` | Show only the error lines and stack traces in the logs of one application. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `cleanup-demo` | Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

The Helm release "java-home" is deployed, its pod is ready, health is UP and the log shows no errors.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-java-startup` | Diagnose a Java (Spring Boot) Deployment that does not start - crashes, memory, probes, missing configuration and Secrets. |
| `diagnose-helm` | Diagnose a Helm release - status, last operation, and whether the objects it created are healthy. |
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

- [docs/23-Java25-Spring-Boot.md](../../docs/23-Java25-Spring-Boot.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
