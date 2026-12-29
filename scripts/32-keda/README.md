# 32-keda - KEDA (event-driven autoscaling)

Install and operate KEDA, and manage its scaling rules (ScaledObjects,
ScaledJobs, TriggerAuthentications). Works with a self-managed KEDA (Helm)
and with the KEDA add-on that Azure AKS manages; the install, upgrade and
uninstall scripts refuse to touch a managed KEDA.

How KEDA scales:
  - A ScaledObject names a workload, limits (min/max replicas) and triggers.
  - KEDA polls each trigger every pollingInterval seconds.
  - From 0 to 1 replica ("activation") KEDA acts itself, when a trigger rises
    above its ACTIVATION threshold. From 1 to N it creates a
    HorizontalPodAutoscaler (keda-hpa-NAME) that compares the trigger with
    its TARGET threshold.
  - After the last trigger went quiet, KEDA waits cooldownPeriod seconds and
    then scales to minReplicaCount (0 = scale to zero).
  - When a trigger cannot be read, the fallback replica count applies.

CPU and memory triggers cannot wake a workload from zero: with no pod there
is no CPU to measure. Scale-to-zero needs an outside signal - a queue length,
a Prometheus query, a schedule, or (for HTTP) the KEDA HTTP add-on, which
holds requests while the first pod starts.

One autoscaler per workload: a ScaledObject and a separate HPA on the same
Deployment fight each other. The scripts check for that before creating one.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `check-keda-prerequisites` | Check that this cluster and this computer are ready for a self-managed KEDA installation. | No | `./check-keda-prerequisites.sh ` |
| `detect-keda-installation` | Find out whether KEDA is installed, by whom (Helm or the AKS add-on) and which parts run. | No | `./detect-keda-installation.sh ` |
| `add-keda-repository` | Add the official KEDA Helm chart repository to this computer (or refresh it). | No | `./add-keda-repository.sh ` |
| `install-keda` | Install KEDA with its official Helm chart (operator, metrics API server, admission webhooks). | Yes | `./install-keda.sh --dry-run` |
| `upgrade-keda` | Upgrade KEDA to the pinned (or given) chart version. | Yes | `./upgrade-keda.sh --dry-run` |
| `uninstall-keda` | Remove KEDA. ScaledObjects stop working and their HPAs disappear; workloads keep their current replica count. | Yes (asks first) | `./uninstall-keda.sh --dry-run` |
| `get-keda-version` | Show the KEDA version - the images that run and the pinned version of this toolkit. | No | `./get-keda-version.sh ` |
| `get-keda-status` | Show a one-page health summary of KEDA - its three components, the external metrics API and the scaling rules. | No | `./get-keda-status.sh ` |
| `get-keda-crds` | List the KEDA CustomResourceDefinitions with served versions and age. | No | `./get-keda-crds.sh ` |
| `get-keda-errors` | Collect signs of trouble in KEDA - unready components, failing ScaledObjects, warning events and error lines in the operator log. | No | `./get-keda-errors.sh --namespace demo` |
| `get-scaled-objects` | List ScaledObjects with target, limits, trigger types and their state (ready, active, fallback, paused). | No | `./get-scaled-objects.sh --namespace demo` |
| `describe-scaled-object` | Show one ScaledObject in full - specification, conditions and the HPA KEDA made for it. | No | `./describe-scaled-object.sh --namespace demo --name java-api-server` |
| `create-scaled-object` | Create or update a ScaledObject for a Deployment with one trigger - cpu, memory, cron, prometheus, rabbitmq, kafka or azure-servicebus. | Yes | `./create-scaled-object.sh --namespace demo --name java-api-server --type cpu --threshold 70 --min-replicas 1 --max-replicas 5 --dry-run` |
| `update-scaled-object` | Change the limits and timing of a ScaledObject (replica limits, polling interval, cooldown). | Yes | `./update-scaled-object.sh --namespace demo --name java-api-server --min-replicas 1 --max-replicas 8 --dry-run` |
| `delete-scaled-object` | Delete a ScaledObject. KEDA removes its HPA; the workload keeps the replica count it has at that moment. | Yes (asks first) | `./delete-scaled-object.sh --namespace demo --name java-api-server --dry-run` |
| `get-scaled-jobs` | List ScaledJobs with their trigger types and limits. | No | `./get-scaled-jobs.sh --namespace demo` |
| `create-scaled-job` | Create or update a ScaledJob that starts one job per waiting RabbitMQ message. | Yes | `./create-scaled-job.sh --namespace demo --name order-job --image busybox:1.37.0 --command 'echo processing one order; sleep 5' --queue-name orders --trigger-auth rabbitmq-auth --dry-run` |
| `delete-scaled-job` | Delete a ScaledJob (jobs that already run are allowed to finish). | Yes (asks first) | `./delete-scaled-job.sh --namespace demo --name order-job --dry-run` |
| `get-trigger-authentication` | List TriggerAuthentications with the Secrets or identity they use (never the values). | No | `./get-trigger-authentication.sh --namespace demo` |
| `create-trigger-authentication` | Create or update a TriggerAuthentication - where a trigger finds its credentials (a Secret or a workload identity). | Yes | `./create-trigger-authentication.sh --namespace demo --name rabbitmq-auth --secret rabbitmq-connection --parameter host=host --dry-run` |
| `get-keda-metrics` | Show what the autoscaler of one ScaledObject currently measures - metric, current value and target. | No | `./get-keda-metrics.sh --namespace demo --name java-api-server` |
| `check-keda-scaler` | Check one ScaledObject end to end - target, triggers, the HPA KEDA made, competing autoscalers and recent events. | No | `./check-keda-scaler.sh --namespace demo --name java-api-server` |
| `watch-keda-scaling` | Watch the autoscalers that KEDA made - current and desired replicas - refreshing until Ctrl+C or the time limit. | No | `./watch-keda-scaling.sh --namespace demo --interval 5 --timeout 10m` |
| `install-keda-scaling` | Install the demonstration's scaling rules (ScaledObjects for the Java applications) with the toolkit's Helm chart. | Yes | `./install-keda-scaling.sh --namespace demo --dry-run` |
| `uninstall-keda-scaling` | Remove the demonstration's scaling rules (the workloads keep their current replica count). | Yes (asks first) | `./uninstall-keda-scaling.sh --namespace demo --dry-run` |
| `get-keda-operator-status` | Show the state of the KEDA operator (it reads the triggers and creates the HPAs). | No | `./get-keda-operator-status.sh ` |
| `get-keda-metrics-server` | Show the state of KEDA's metrics API server (it serves trigger values to the HPAs). | No | `./get-keda-metrics-server.sh ` |
| `get-keda-webhook-status` | Show the state of KEDA's admission webhooks (they refuse invalid or conflicting ScaledObjects). | No | `./get-keda-webhook-status.sh ` |
| `pause-scaled-object` | Pause a ScaledObject: KEDA stops scaling and (optionally) holds a fixed number of replicas. | Yes | `./pause-scaled-object.sh --namespace demo --name java-api-server --replicas 0 --dry-run` |
| `resume-scaled-object` | Resume a paused ScaledObject: KEDA scales again from the triggers. | Yes | `./resume-scaled-object.sh --namespace demo --name java-api-server  --dry-run` |

More: [docs/26-KEDA-Autoscaling.md](../../docs/26-KEDA-Autoscaling.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://keda.sh/docs/latest/concepts/scaling-deployments/>
- <https://keda.sh/docs/latest/reference/scaledobject-spec/>
- <https://keda.sh/docs/latest/scalers/>
- <https://learn.microsoft.com/azure/aks/keda-about>
