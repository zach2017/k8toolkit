# Kubernetes Basics

> The few ideas you need: cluster, node, pod, Deployment, Service, namespace - and how to look at each.

This guide has 18 parts, always in the same order. New to the topic? Read parts 1 to 6. In a hurry? Go to part 10.

| | | |
|---|---|---|
| [1. What it is](#1-what-it-is) | [2. Why it matters](#2-why-it-matters) | [3. How it works](#3-how-it-works) |
| [4. Grocery store analogy](#4-grocery-store-analogy) | [5. School analogy](#5-school-analogy) | [6. Architecture diagram](#6-architecture-diagram) |
| [7. Prerequisites](#7-prerequisites) | [8. Installation steps](#8-installation-steps) | [9. Configuration](#9-configuration) |
| [10. Commands](#10-commands) | [11. Explanation of every command](#11-explanation-of-every-command) | [12. Expected output](#12-expected-output) |
| [13. Verification](#13-verification) | [14. Common mistakes](#14-common-mistakes) | [15. Troubleshooting](#15-troubleshooting) |
| [16. Security considerations](#16-security-considerations) | [17. Cleanup](#17-cleanup) | [18. Official links](#18-official-links) |

## 1. What it is

Kubernetes runs programs in containers on a group of computers and keeps them running. You describe what you want - "three copies of this program" - and Kubernetes makes it so, again and again.

A **pod** is one running copy. A **Deployment** keeps the right number of pods alive. A **Service** is one stable address for those pods. A **namespace** is a room that keeps one team's things apart from another's.

## 2. Why it matters

When a computer fails or a program crashes, Kubernetes starts a replacement without anyone getting up at night. When more visitors come, it can start more copies. That is why most modern platforms are built on it.

## 3. How it works

You talk to the **API server** - with `kubectl` or with this toolkit. The API server stores what you asked for. Controllers compare that wish with reality and act: start a pod, replace a failed one, update an address list.

On every **node** (a worker computer) an agent called kubelet starts the containers the node was given.

## 4. Grocery store analogy

A cluster is like the whole grocery store: many departments working together under one roof.

## 5. School analogy

A cluster is like the whole school: many buildings and classrooms run as one place.

## 6. Architecture diagram

**Kubernetes architecture**

```mermaid
flowchart TB
  subgraph CP["Control plane"]
    API["API server"]
    ETCD[("etcd")]
    SCH["Scheduler"]
    CM["Controller manager"]
    API --- ETCD
    SCH --> API
    CM --> API
  end
  subgraph N1["Worker node 1"]
    K1["kubelet"]
    P1["Pod"]
    P2["Pod"]
  end
  subgraph N2["Worker node 2"]
    K2["kubelet"]
    P3["Pod"]
  end
  U["kubectl and this toolkit"] --> API
  API --> K1
  API --> K2
  K1 --> P1
  K1 --> P2
  K2 --> P3
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` and a kubeconfig file that reaches a cluster.
- Permission to read pods, deployments and services in at least one namespace.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Nothing to install for this guide: it only reads.
2. See who and where you are: `get-cluster-info`.
3. Walk from big to small: `get-nodes`, `list-namespaces`, `get-deployments`, `get-pods`.
4. Look closely at one pod: `describe-pod`, then `get-pod-logs`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Show the addresses of the control plane and core services | `./scripts/02-cluster/get-cluster-info.sh` | `scripts\02-cluster\get-cluster-info.bat` |
| List nodes with status, roles, version, address, CPU and memory | `./scripts/05-nodes/get-nodes.sh` | `scripts\05-nodes\get-nodes.bat` |
| List namespaces with status, Istio injection label, Pod Security level and age | `./scripts/04-namespaces/list-namespaces.sh` | `scripts\04-namespaces\list-namespaces.bat` |
| List Deployments with ready replicas, age and images | `./scripts/06-deployments/get-deployments.sh --namespace demo` | `scripts\06-deployments\get-deployments.bat --namespace demo` |
| List pods with readiness, status, restarts, node and age | `./scripts/07-pods/get-pods.sh --namespace demo` | `scripts\07-pods\get-pods.bat --namespace demo` |
| List Services with type, addresses, ports and pod selector | `./scripts/10-services/get-services.sh --namespace demo` | `scripts\10-services\get-services.bat --namespace demo` |
| Print the full kubectl description of one pod, including recent events | `./scripts/07-pods/describe-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` | `scripts\07-pods\describe-pod.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| Print the logs of one pod | `./scripts/08-logs/get-pod-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` | `scripts\08-logs\get-pod-logs.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q` |
| List recent events from every namespace, oldest first | `./scripts/02-cluster/get-cluster-events.sh --type Warning` | `scripts\02-cluster\get-cluster-events.bat --type Warning` |

## 11. Explanation of every command

### `get-cluster-info`

Show the addresses of the control plane and core services.

A cluster is like the whole grocery store: many departments working together under one roof. This script reads the current cluster parts and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl cluster-info`

### `get-nodes`

List nodes with status, roles, version, address, CPU and memory.

A node is like one work area of the store with its own counters and power outlets; employees (pods) are placed on it. This script reads the current nodes and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get nodes [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/05-nodes/get-nodes.sh --output json`

### `list-namespaces`

List namespaces with status, Istio injection label, Pod Security level and age.

A namespace is like one department of the store (bakery, dairy): the same building, but its own shelves and its own staff list. This script lists the namespaces that exist right now.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get namespaces [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/04-namespaces/list-namespaces.sh --output json`

### `get-deployments`

List Deployments with ready replicas, age and images.

A Deployment is like the staffing plan for one counter: it says how many employees should be working and which uniform (image) they wear. This script reads the current deployments and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get deployments [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/06-deployments/get-deployments.sh --namespace demo --output json`

### `get-pods`

List pods with readiness, status, restarts, node and age.

A pod is like one employee at a workstation: the place where the work actually happens. This script reads the current pods and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get pods [--selector=<selector>] [--field-selector=<field-selector>] -o go-template=<columns>`
- **Another example:** `./scripts/07-pods/get-pods.sh --namespace demo --output json`

### `get-services`

List Services with type, addresses, ports and pod selector.

A Service is like the phone number of a department: you call one number and whoever is on duty answers. This script reads the current services and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get services [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/10-services/get-services.sh --namespace demo --output json`

### `describe-pod`

Print the full kubectl description of one pod, including recent events.

A pod is like one employee at a workstation: the place where the work actually happens. This script prints the full details of one pod, including recent events, so you can read its whole story.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl describe pod <pod>`

### `get-pod-logs`

Print the logs of one pod.

Logs are the notebook an employee keeps during the shift: every line says what happened and when. This script reads the current logs and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl logs <pod> [--since --tail --previous --timestamps -c <container>]`
- **Another example:** `./scripts/08-logs/get-pod-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --since 30m --tail 500 --timestamps`

### `get-cluster-events`

List recent events from every namespace, oldest first.

Events are the announcements over the store loudspeaker: short notices about what just happened. This script reads the current events and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get events --sort-by=.lastTimestamp [--field-selector=type=<type>] -o go-template=<columns>`
- **Another example:** `./scripts/02-cluster/get-cluster-events.sh --output json`

## 12. Expected output

| Script | What you should see |
|---|---|
| `get-cluster-info` | The URL of the Kubernetes control plane and of core add-ons such as CoreDNS. |
| `get-nodes` | A table with one row per item. Columns: NAME, STATUS, ROLES, VERSION, INTERNAL-IP, CPU, MEMORY, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `list-namespaces` | A table with one row per item. Columns: NAME, STATUS, ISTIO-INJECTION, ISTIO-REVISION, POD-SECURITY, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-deployments` | A table with one row per item. Columns: NAMESPACE, NAME, READY, UP-TO-DATE, AVAILABLE, AGE, IMAGES. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-pods` | A table with one row per item. Columns: NAMESPACE, NAME, READY, STATUS, RESTARTS, NODE, IP, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-services` | A table with one row per item. Columns: NAMESPACE, NAME, TYPE, CLUSTER-IP, EXTERNAL-IP, PORTS, AGE, SELECTOR. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `describe-pod` | The requested information on standard output. Progress and hints go to standard error. |
| `get-pod-logs` | The requested information on standard output. Progress and hints go to standard error. |
| `get-cluster-events` | A table with one row per item. Columns: NAMESPACE, LAST-SEEN, TYPE, REASON, OBJECT, COUNT, MESSAGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/02-cluster/get-cluster-health.sh` - Check the health endpoints of the API server, the nodes and the core add-ons.
- `./scripts/02-cluster/get-control-plane-status.sh` - Show what can be seen of the control plane and say clearly when the platform manages it.
- `./scripts/07-pods/get-unhealthy-pods.sh --namespace demo` - List pods that are not healthy (not Running or Succeeded, or Running but not Ready).

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Thinking a pod is permanent. | Pods come and go. Use the Deployment to change things and the Service to reach them. |
| Reading "Running" as "working". | Look at READY too. A running pod that is not ready gets no traffic. |
| Forgetting the namespace. | Most objects live in a namespace. Add `--namespace`, or set it in the profile. |
| Deleting a pod to "fix" it. | Find the cause first with `diagnose-pod`. The replacement will fail the same way. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| A pod restarts again and again. | `diagnose-crashloop` |
| A pod stays Pending. | `diagnose-pending-pod` |
| An image cannot be pulled. | `diagnose-image-pull` |
| A Service does not answer. | `diagnose-service` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Reading a cluster needs permissions too: ask for read-only access if that is all you need.
- Logs and descriptions can hold private data. The toolkit masks known secrets, but treat output as internal.
- Never use a cluster administrator account for daily work.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

This guide creates nothing, so there is nothing to clean up.

## 18. Official links

- <https://kubernetes.io/docs/concepts/overview/components/>
- <https://kubernetes.io/docs/tasks/debug/debug-cluster/>
- <https://kubernetes.io/docs/reference/using-api/health-checks/>
- <https://kubernetes.io/docs/concepts/architecture/nodes/>
- <https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/>
- <https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/>
- <https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/>
- <https://kubernetes.io/docs/concepts/policy/resource-quotas/>
- <https://kubernetes.io/docs/concepts/security/pod-security-admission/>
- <https://kubernetes.io/docs/concepts/workloads/controllers/deployment/>

---

Next: [Tool Installation](03-Tool-Installation.md) - Back to the [list of guides](README.md).
