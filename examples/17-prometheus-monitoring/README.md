# Example 17: Monitoring with Prometheus and Grafana

## What you will learn

How metrics are collected from the applications, how to ask Prometheus a question, and how dashboards are loaded.

## Picture it

**In a grocery store:** The store counts customers at the door, items per till and the temperature of every freezer - and draws them on a board in the office.

**In a school:** Attendance, marks and room temperatures are written down every hour, so that a problem shows up as a line going the wrong way.

## What you need

- kubectl
- helm
- an application with metrics (example 04 or 11)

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
| `get-cluster-capacity` | List CPU, memory and pod capacity of every node, and what is left for workloads. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `run-monitoring-demo` | Install Prometheus and Grafana with the demonstration dashboards and alerts (or reuse an existing Prometheus). |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `get-prometheus-status` | Show a one-page health summary of Prometheus - pods, readiness, scrape targets and firing alerts. |
| `check-prometheus-targets` | Check that Prometheus has targets, that none is down, and that the monitors the toolkit expects are present. |
| `get-grafana-status` | Show the state of Grafana - pods, Service, administrator secret, data sources and dashboards. |
| `check-service-monitors` | Check the ServiceMonitors of a namespace - does each one select a Service, and does that Service have the named port? |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `query-prometheus` | Run a PromQL query and show the current result - one row per series. |
| `check-java-metrics` | Check that the metrics of the Java (Spring Boot) applications in a namespace arrive in Prometheus. |
| `list-grafana-dashboards` | List the dashboards that are provided to Grafana through ConfigMaps, with their folder. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `cleanup-demo` | Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

Prometheus scrapes the applications, the query "up" returns their targets, and the toolkit's dashboards are listed in Grafana.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-prometheus` | Diagnose monitoring - is Prometheus up, does it scrape, and what is it missing? |
| `check-prometheus-scraping` | Check whether the pods of a namespace are scraped by Prometheus, and why not if they are missing. |
| `get-prometheus-targets` | List what Prometheus scrapes - every target with its health and last error. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

`05-cleanup` removes what this example created, and only that. It deletes things, so it asks for a clear yes:

```bash
./05-cleanup.sh --profile kind --namespace demo --dry-run   # look first
./05-cleanup.sh --profile kind --namespace demo --yes       # then delete
```

Every cleanup line is optional: a part that was never created is skipped with a note. The namespace itself and anything you created by hand are left alone.

## Read more

- [docs/27-Prometheus-Queries.md](../../docs/27-Prometheus-Queries.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
