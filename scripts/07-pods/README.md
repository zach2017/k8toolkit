# 07-pods - Pod Management

List, inspect, wait for, connect to and delete pods. Deleting a pod that a
controller (Deployment, StatefulSet, DaemonSet, Job) manages makes Kubernetes
create a replacement, so "delete" usually means "restart this one copy".
Diagnostic output never prints environment variable values or mounted secrets.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `get-pods` | List pods with readiness, status, restarts, node and age. | No | `./get-pods.sh --namespace demo` |
| `get-pod-status` | Show the phase, conditions and container states of one pod. | No | `./get-pod-status.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-pod-details` | Show identity, ownership, scheduling and network details of one pod. | No | `./get-pod-details.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `describe-pod` | Print the full kubectl description of one pod, including recent events. | No | `./describe-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-pod-yaml` | Print the live YAML of one pod. | No | `./get-pod-yaml.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-pod-containers` | List the containers of pods with their image, readiness, restarts and state. | No | `./get-pod-containers.sh --namespace demo` |
| `get-pod-images` | List the container images (and resolved image IDs) that pods are running. | No | `./get-pod-images.sh --namespace demo` |
| `get-pod-ip` | Show the pod IP and host IP of pods. | No | `./get-pod-ip.sh --namespace demo` |
| `get-pod-node` | Show which node each pod is running on. | No | `./get-pod-node.sh --namespace demo` |
| `get-pod-ports` | List the container ports that pods declare. | No | `./get-pod-ports.sh --namespace demo` |
| `get-pod-restarts` | List containers that have restarted, with the reason of the last termination. | No | `./get-pod-restarts.sh --namespace demo` |
| `get-pod-resource-usage` | Show current CPU and memory use of pods and their containers. | No | `./get-pod-resource-usage.sh --namespace demo` |
| `get-pod-cpu` | List pods sorted by current CPU use, highest first. | No | `./get-pod-cpu.sh --namespace demo` |
| `get-pod-memory` | List pods sorted by current memory use, highest first. | No | `./get-pod-memory.sh --namespace demo` |
| `get-pod-events` | List the events recorded for one pod, oldest first. | No | `./get-pod-events.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-pod-errors` | List containers that are waiting or terminated with an error, with reason and message. | No | `./get-pod-errors.sh --namespace demo` |
| `get-pod-conditions` | Show the conditions of one pod (PodScheduled, Initialized, ContainersReady, Ready). | No | `./get-pod-conditions.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-pod-probes` | Show the startup, readiness and liveness probes of each container. | No | `./get-pod-probes.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-pod-security-context` | Show the security settings of a pod and its containers. | No | `./get-pod-security-context.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-pod-service-account` | Show the service account of pods and whether its token is mounted. | No | `./get-pod-service-account.sh --namespace demo` |
| `get-pod-volume-mounts` | List where each container mounts its volumes, and the kind of each volume. | No | `./get-pod-volume-mounts.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `get-running-pods` | List pods whose phase is Running. | No | `./get-running-pods.sh --namespace demo` |
| `get-pending-pods` | List pods that are stuck in Pending (not scheduled or still starting). | No | `./get-pending-pods.sh --namespace demo` |
| `get-failed-pods` | List pods whose phase is Failed (all containers stopped, at least one with an error). | No | `./get-failed-pods.sh --namespace demo` |
| `get-terminating-pods` | List pods that are being deleted and have not finished terminating. | No | `./get-terminating-pods.sh --namespace demo` |
| `get-crashloop-pods` | List containers that are in CrashLoopBackOff. | No | `./get-crashloop-pods.sh --namespace demo` |
| `get-image-pull-errors` | List containers that cannot pull their image (ImagePullBackOff, ErrImagePull, InvalidImageName). | No | `./get-image-pull-errors.sh --namespace demo` |
| `get-oom-killed-pods` | List containers that were stopped because they used more memory than their limit (OOMKilled). | No | `./get-oom-killed-pods.sh --namespace demo` |
| `get-unhealthy-pods` | List pods that are not healthy (not Running or Succeeded, or Running but not Ready). | No | `./get-unhealthy-pods.sh --namespace demo` |
| `wait-for-pod` | Wait until a pod is Ready (or another condition holds), up to the time limit. | No | `./wait-for-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| `watch-pods` | Refresh the pod list every few seconds until Ctrl+C or the time limit. | No | `./watch-pods.sh --namespace demo` |
| `exec-pod` | Run a command inside a container of a pod (interactive shell with --tty). | Yes | `./exec-pod.sh --pod grocery-api-7d9f8b6c5-x2x4q -- ls -l /tmp` |
| `port-forward-pod` | Open a temporary tunnel from a local port to a port of one pod. | No | `./port-forward-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --local-port 8080 --remote-port 8080` |
| `copy-file-to-pod` | Copy a local file into a container of a pod. | Yes | `./copy-file-to-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --local-path ./notes.txt --remote-path /tmp/notes.txt` |
| `copy-file-from-pod` | Copy a file from a container of a pod to this computer. | No | `./copy-file-from-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --remote-path /tmp/notes.txt --local-path ./notes.txt` |
| `delete-pod` | Delete one pod after confirmation; its controller normally starts a replacement. | Yes (asks first) | `./delete-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |

More: [docs/02-Kubernetes-Basics.md](../../docs/02-Kubernetes-Basics.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://kubernetes.io/docs/concepts/workloads/pods/>
- <https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/>
