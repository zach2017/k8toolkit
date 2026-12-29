# 33-autoscaling - Autoscaling and load tests

Work with HorizontalPodAutoscalers, the metrics they need, and controlled
load to watch scaling happen.

Load tests in this toolkit are deliberately tame. Every one of them is:
  - off by default and started only by you, after a confirmation;
  - rate-limited (at most 50 requests per second per generator);
  - time-limited (at most 15 minutes; Kubernetes ends the Job by itself);
  - aimed at demonstration Services only (label
    app.kubernetes.io/part-of=k8s-platform-toolkit) unless you insist;
  - easy to stop (Ctrl+C, or stop-load-test);
  - small enough for a laptop.
They show scaling; they do not measure performance.

What to expect: an HPA reacts within 15 to 30 seconds to more load and
scales down only after a quiet period (five minutes by default; shorter in
the toolkit's rules). KEDA wakes a workload from zero within one polling
interval, plus the time the pod needs to start.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `install-metrics-server` | Install Metrics Server, the source of CPU and memory numbers for 'kubectl top' and for CPU or memory based autoscaling. | Yes | `./install-metrics-server.sh --dry-run` |
| `check-metrics-api` | Check the metrics APIs that autoscalers read - resource metrics (CPU, memory), custom metrics and external metrics. | No | `./check-metrics-api.sh --namespace demo` |
| `get-resource-metrics` | Show the current CPU and memory use of the pods in a namespace (optionally per container). | No | `./get-resource-metrics.sh --namespace demo` |
| `get-hpa` | List HorizontalPodAutoscalers with target, current and desired replicas, limits and who made them. | No | `./get-hpa.sh --namespace demo` |
| `describe-hpa` | Show one HorizontalPodAutoscaler in detail - metrics with current and target values, conditions and events. | No | `./describe-hpa.sh --namespace demo --name grocery-api` |
| `create-hpa` | Create or update a HorizontalPodAutoscaler that scales a Deployment on CPU and/or memory use. | Yes | `./create-hpa.sh --namespace demo --name grocery-api --cpu-percent 70 --min-replicas 1 --max-replicas 5 --dry-run` |
| `update-hpa` | Change the replica limits of a HorizontalPodAutoscaler. | Yes | `./update-hpa.sh --namespace demo --name grocery-api --min-replicas 2 --max-replicas 10 --dry-run` |
| `delete-hpa` | Delete a HorizontalPodAutoscaler (the workload keeps the replica count it has at that moment). | Yes (asks first) | `./delete-hpa.sh --namespace demo --name grocery-api --dry-run` |
| `watch-hpa` | Refresh the list of HorizontalPodAutoscalers every few seconds until Ctrl+C or the time limit. | No | `./watch-hpa.sh --namespace demo --interval 5 --timeout 10m` |
| `watch-replica-count` | Refresh the replica counts of the Deployments in a namespace until Ctrl+C or the time limit. | No | `./watch-replica-count.sh --namespace demo --interval 5 --timeout 10m` |
| `get-autoscaling-events` | List the events about scaling - decisions of HPAs and KEDA, and replica changes of Deployments. | No | `./get-autoscaling-events.sh --namespace demo` |
| `check-scaling-target` | Check that a Deployment is fit to be autoscaled - requests set, healthy, and ruled by exactly one autoscaler. | No | `./check-scaling-target.sh --namespace demo --deployment grocery-api` |
| `generate-http-traffic` | Send a bounded, rate-limited stream of HTTP requests to a demonstration Service from a test pod, in the foreground. | Yes | `./generate-http-traffic.sh --namespace demo --service java-api-server --path /api/hello --requests 200 --rate 5 --duration 60 --yes` |
| `start-load-test` | Start a bounded, rate-limited load test as a Kubernetes Job that ends by itself. | Yes | `./start-load-test.sh --namespace demo --service java-api-server --path /api/hello --dry-run` |
| `stop-load-test` | Stop a running load test at once - delete the load test Job and tell a foreground traffic generator to end. | Yes | `./stop-load-test.sh --namespace demo --dry-run` |
| `generate-queue-messages` | Publish a number of demonstration messages to a RabbitMQ queue, to give a queue-driven autoscaler something to react to. | Yes | `./generate-queue-messages.sh --namespace demo --queue orders --count 20` |
| `deploy-queue-worker` | Deploy the demonstration worker - a tiny Deployment that takes messages from a RabbitMQ queue one by one, so a queue-driven autoscaler has something to scale. | Yes | `./deploy-queue-worker.sh --namespace demo --dry-run` |
| `consume-queue-messages` | Take demonstration messages out of a RabbitMQ queue (and show what is left), to let a queue-driven autoscaler scale back. | Yes | `./consume-queue-messages.sh --namespace demo --queue orders --count 20` |
| `verify-scale-to-zero` | Verify that a workload reaches zero replicas once its triggers are quiet. | No | `./verify-scale-to-zero.sh --namespace demo --deployment queue-worker` |
| `generate-scaling-report` | Write a report of the autoscaling set-up and recent scaling activity of a namespace. | No | `./generate-scaling-report.sh --namespace demo --output markdown --output-file ./reports/scaling-demo.md` |
| `verify-scale-up` | Verify that a Deployment scaled UP to at least a given number of ready replicas. | No | `./verify-scale-up.sh --namespace demo --deployment java-api-server` |
| `verify-scale-down` | Verify that a Deployment scaled DOWN to at most a given number of ready replicas. | No | `./verify-scale-down.sh --namespace demo --deployment java-api-server` |

More: [docs/26-KEDA-Autoscaling.md](../../docs/26-KEDA-Autoscaling.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/>
- <https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/>
- <https://keda.sh/docs/latest/concepts/scaling-deployments/>
