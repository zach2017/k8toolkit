# 06-deployments - Deployments and Workloads

Create, inspect, update, scale, restart, roll back and delete Deployments, and
list the other workload kinds (ReplicaSets, StatefulSets, DaemonSets, Jobs,
CronJobs). Change scripts show the target cluster and namespace first and
support --dry-run.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-deployments` | List Deployments with ready replicas, age and images. | No | `./get-deployments.sh --namespace demo` |
| `get-deployment-status` | Show the replica counts, rollout conditions and strategy of one Deployment. | No | `./get-deployment-status.sh --namespace demo --name grocery-api` |
| `describe-deployment` | Print the full kubectl description of one Deployment, including events. | No | `./describe-deployment.sh --namespace demo --name grocery-api` |
| `get-deployment-images` | List the container images that Deployments are set to run. | No | `./get-deployment-images.sh --namespace demo` |
| `get-deployment-replicas` | Show desired, updated, ready and available replica counts of Deployments. | No | `./get-deployment-replicas.sh --namespace demo` |
| `get-deployment-history` | Show the rollout history (revisions) of one Deployment. | No | `./get-deployment-history.sh --namespace demo --name grocery-api` |
| `get-deployment-events` | List the events recorded for one Deployment. | No | `./get-deployment-events.sh --namespace demo --name grocery-api` |
| `get-deployment-errors` | Show what is wrong with one Deployment (rollout conditions, missing replicas, failing pods, warnings). | No | `./get-deployment-errors.sh --namespace demo --name grocery-api` |
| `get-deployment-yaml` | Print the live YAML of one Deployment. | No | `./get-deployment-yaml.sh --namespace demo --name grocery-api` |
| `create-deployment` | Create or update a Deployment from command-line options, with safe defaults. | Yes | `./create-deployment.sh --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0 --replicas 2 --port 8080` |
| `apply-deployment` | Apply a Deployment manifest file (create or update), with a server-side dry run on request. | Yes | `./apply-deployment.sh --namespace demo --file ./manifest.yaml --dry-run` |
| `update-deployment-image` | Change the image of one container of a Deployment and start a rolling update. | Yes | `./update-deployment-image.sh --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0` |
| `restart-deployment` | Restart every pod of a Deployment one after another (rolling restart). | Yes | `./restart-deployment.sh --namespace demo --name grocery-api` |
| `scale-deployment` | Set the number of replicas of a Deployment. | Yes | `./scale-deployment.sh --namespace demo --name grocery-api --replicas 3` |
| `pause-deployment` | Pause rollouts of a Deployment so that several changes can be made before pods are replaced. | Yes | `./pause-deployment.sh --namespace demo --name grocery-api` |
| `resume-deployment` | Resume rollouts of a paused Deployment. | Yes | `./resume-deployment.sh --namespace demo --name grocery-api` |
| `rollback-deployment` | Return a Deployment to its previous revision (or to a chosen one). | Yes | `./rollback-deployment.sh --namespace demo --name grocery-api` |
| `delete-deployment` | Delete a Deployment and its pods after confirmation. | Yes (asks first) | `./delete-deployment.sh --namespace demo --name grocery-api` |
| `wait-for-deployment` | Wait until a Deployment has finished rolling out, up to the time limit. | No | `./wait-for-deployment.sh --namespace demo --name grocery-api` |
| `watch-deployment` | Refresh the status of Deployments every few seconds until Ctrl+C or the time limit. | No | `./watch-deployment.sh --namespace demo --name grocery-api --interval 2 --timeout 5m` |
| `check-deployment-readiness` | Check that a Deployment has readiness probes and that all of its replicas are Ready. | No | `./check-deployment-readiness.sh --namespace demo --name grocery-api` |
| `check-deployment-liveness` | Check that a Deployment has liveness probes and that its containers are not being restarted. | No | `./check-deployment-liveness.sh --namespace demo --name grocery-api` |
| `check-deployment-resources` | Check that every container of a Deployment declares CPU and memory requests and a memory limit. | No | `./check-deployment-resources.sh --namespace demo --name grocery-api` |
| `get-replicasets` | List ReplicaSets with desired, current and ready pods and the Deployment that owns them. | No | `./get-replicasets.sh --namespace demo` |
| `get-statefulsets` | List StatefulSets with ready replicas, service name and age. | No | `./get-statefulsets.sh --namespace demo` |
| `get-daemonsets` | List DaemonSets with desired, ready and available pods. | No | `./get-daemonsets.sh --namespace demo` |
| `get-jobs` | List Jobs with completions, state and duration. | No | `./get-jobs.sh --namespace demo` |
| `get-cronjobs` | List CronJobs with schedule, suspension state and last run. | No | `./get-cronjobs.sh --namespace demo` |
| `create-job` | Create a one-off Job that runs a container to completion. | Yes | `./create-job.sh --namespace demo --name hello-job --image busybox --tag 1.37.0 --arg date` |
| `run-cronjob` | Start a Job right now from the template of a CronJob. | Yes | `./run-cronjob.sh --namespace demo --name nightly-report` |
| `suspend-cronjob` | Stop a CronJob from starting new runs, without deleting it. | Yes | `./suspend-cronjob.sh --namespace demo --name grocery-api` |
| `resume-cronjob` | Let a suspended CronJob start runs again on its schedule. | Yes | `./resume-cronjob.sh --namespace demo --name grocery-api` |
| `get-failed-jobs` | List Jobs that have failed pods or a Failed condition. | No | `./get-failed-jobs.sh --namespace demo` |
| `get-pod-disruption-budgets` | List PodDisruptionBudgets and how many pods may be disrupted right now. | No | `./get-pod-disruption-budgets.sh --namespace demo` |
| `restart-statefulset` | Restart every pod of a StatefulSet one after another (rolling restart). | Yes | `./restart-statefulset.sh --namespace demo --name my-statefulset --dry-run` |
| `restart-daemonset` | Restart every pod of a DaemonSet one after another (rolling restart). | Yes | `./restart-daemonset.sh --namespace demo --name my-daemonset --dry-run` |

More: [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/>
- <https://kubernetes.io/docs/concepts/workloads/controllers/job/>
- <https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/>
