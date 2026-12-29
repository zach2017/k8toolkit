# Kind Guide

> A small Kubernetes cluster inside Docker on your own computer - the easiest place to try everything.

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

Kind ("Kubernetes in Docker") runs a whole cluster as Docker containers on your computer. It starts in a minute and is deleted in a second.

## 2. Why it matters

You can break it without hurting anyone. That makes it the right place for the examples and for your first steps with Istio, Keycloak and KEDA.

## 3. How it works

Each Kind "node" is a Docker container. Images you build must be brought into those containers: either loaded directly (`load-image-into-kind`) or pushed to a small local registry that the nodes can reach.

Kind has no cloud load balancer. The toolkit gives the Istio gateway fixed ports (30080 and 30443) and the cluster file `manifests/kind/kind-cluster.yaml` maps ports 80 and 443 of your computer to them.

## 4. Grocery store analogy

Kind is like a practice store built inside a warehouse: small, cheap and safe to experiment in.

## 5. School analogy

Kind is like a model school built for teacher training: small and safe to practise in.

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

- Docker (Docker Desktop, or Docker Engine on Linux).
- The program `kind` and `kubectl`.
- About 8 GB of free memory for the complete demonstration.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Check the tools: `check-kind` and `check-docker`.
2. Create the cluster yourself - the toolkit does not create clusters for you: `kind create cluster --name demo-cluster --config manifests/kind/kind-cluster.yaml`.
3. Create the profile: `initialize-config` with `--name kind`.
4. Check it: `get-kind-cluster-status` and `check-kind-port-mappings`.
5. Optional: a local registry with `create-local-registry` and `connect-kind-registry`.
6. Run a demonstration: `run-basic-demo` with `--profile kind`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `CLUSTER_NAME` | `(empty)` | Name of the Kind cluster. |
| `KUBE_CONTEXT` | `(empty)` | For Kind this is `kind-` plus the cluster name. |
| `REGISTRY_HOST` | `(empty)` | Local registry, or empty to load images directly. |
| `IMAGE_PULL_POLICY` | `IfNotPresent` | IfNotPresent, so that loaded images are used. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check that Kind is installed and new enough | `./scripts/00-prerequisites/check-kind.sh` | `scripts\00-prerequisites\check-kind.bat` |
| List the Kind clusters on this computer | `./scripts/18-kind/list-kind-clusters.sh` | `scripts\18-kind\list-kind-clusters.bat` |
| Check that a Kind cluster exists, its node containers run and its API server answers | `./scripts/18-kind/get-kind-cluster-status.sh --cluster-name demo-cluster` | `scripts\18-kind\get-kind-cluster-status.bat --cluster-name demo-cluster` |
| List the node containers of a Kind cluster with image, status and published ports | `./scripts/18-kind/get-kind-nodes.sh --cluster-name demo-cluster` | `scripts\18-kind\get-kind-nodes.bat --cluster-name demo-cluster` |
| Copy a local Docker image straight into the nodes of a Kind cluster (no registry needed) | `./scripts/18-kind/load-image-into-kind.sh --image java-api-server:1.0.0 --cluster-name demo-cluster` | `scripts\18-kind\load-image-into-kind.bat --image java-api-server:1.0.0 --cluster-name demo-cluster` |
| Start a local container registry on localhost:5001 (or show that it already runs) | `./scripts/18-kind/create-local-registry.sh` | `scripts\18-kind\create-local-registry.bat` |
| Teach the nodes of a Kind cluster that localhost:5001 means the local registry container | `./scripts/18-kind/connect-kind-registry.sh --cluster-name demo-cluster` | `scripts\18-kind\connect-kind-registry.bat --cluster-name demo-cluster` |
| Check that the local registry runs, is reachable from this computer and is wired into the Kind nodes | `./scripts/18-kind/check-kind-registry.sh --cluster-name demo-cluster` | `scripts\18-kind\check-kind-registry.bat --cluster-name demo-cluster` |
| Show which ports of a Kind cluster are published on this computer and what to do when none are | `./scripts/18-kind/check-kind-port-mappings.sh --cluster-name demo-cluster` | `scripts\18-kind\check-kind-port-mappings.bat --cluster-name demo-cluster` |
| Inspect the Docker network of Kind and explain which address means what | `./scripts/18-kind/check-kind-network.sh --cluster-name demo-cluster` | `scripts\18-kind\check-kind-network.bat --cluster-name demo-cluster` |

## 11. Explanation of every command

### `check-kind`

Check that Kind is installed and new enough.

Before a grocery store can open, the tills and the scales must work. This script checks one tool: Kind is used only for local Kind clusters (load images, inspect nodes). It tells you whether the tool is installed, which version you have and which version is the minimum.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kind get clusters`
- **Another example:** `./scripts/00-prerequisites/check-kind.sh --output json`

### `list-kind-clusters`

List the Kind clusters on this computer.

Kind is like a practice store built inside a warehouse: small, cheap and safe to experiment in. This script lists the Kind clusters that exist right now.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kind get clusters`

### `get-kind-cluster-status`

Check that a Kind cluster exists, its node containers run and its API server answers.

Kind is like a practice store built inside a warehouse: small, cheap and safe to experiment in. This script reads the current Kind clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker info --format {{.ServerVersion}}`
  - `kind get clusters`
  - `docker ps --all --filter=label=io.x-k8s.kind.cluster=<cluster-name> --format {{.Names}}: {{.Status}} ({{.Image}})`
  - `docker ps --all --filter=label=io.x-k8s.kind.cluster=<cluster-name> --filter=status=exited --format {{.Names}}`
  - `kubectl --context=kind-<cluster-name> --request-timeout=10s get --raw=/readyz`
- **Another example:** `./scripts/18-kind/get-kind-cluster-status.sh --cluster-name demo-cluster --output json`

### `get-kind-nodes`

List the node containers of a Kind cluster with image, status and published ports.

Kind is like a practice store built inside a warehouse: small, cheap and safe to experiment in. This script reads the current Kind clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker ps --all --filter=label=io.x-k8s.kind.cluster=<cluster-name> --format {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}`
- **Another example:** `./scripts/18-kind/get-kind-nodes.sh --cluster-name demo-cluster --output json`

### `load-image-into-kind`

Copy a local Docker image straight into the nodes of a Kind cluster (no registry needed).

A Kind node is a computer inside your computer, with its own shelf of images. Building an image puts it on YOUR shelf, not on the node's. This script carries the image over to the node's shelf, so a pod can start from it without any registry.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `kind load docker-image <image> --name=<cluster-name> [--nodes=<nodes>]`
- **Another example:** `./scripts/18-kind/load-image-into-kind.sh --image localhost:5001/java-api-server:1.0.0 --cluster-name demo-cluster --dry-run`

### `create-local-registry`

Start a local container registry on localhost:5001 (or show that it already runs).

Kind is like a practice store built inside a warehouse: small, cheap and safe to experiment in. This script creates new Kind clusters from the options you give it.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker inspect --type=container <registry-name> --format {{.Name}}`
  - `docker inspect --type=container <registry-name> --format {{.State.Running}}`
  - `docker start <registry-name>`
  - `docker run --detach --restart=always --publish=127.0.0.1:<registry-port>:5000 --network=bridge --name=<registry-name> <image>`
- **Another example:** `./scripts/18-kind/create-local-registry.sh --registry-port 5001 --dry-run`

### `connect-kind-registry`

Teach the nodes of a Kind cluster that localhost:5001 means the local registry container.

Inside a Kind node, 'localhost' means the node itself - not your computer. So when a node is asked to pull localhost:5001/app, it would look in the wrong place. This script leaves a note on every node: 'localhost:5001 really lives at kind-registry:5000', and plugs the registry into the same Docker network as the nodes.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `docker inspect --type=container <registry-name> --format {{.Name}}`
  - `kind get nodes --name=<cluster-name>`
  - `docker exec <_> grep -q config_path /etc/containerd/config.toml`
  - `docker exec <_> mkdir -p /etc/containerd/certs.d/localhost:<registry-port>`
  - `docker cp <tmp>/hosts.toml <_>:/etc/containerd/certs.d/localhost:<registry-port>/hosts.toml`
  - `docker network inspect kind --format {{range .Containers}}{{println .Name}}{{end}}`
  - ... and 2 more (see `--help`)
- **Another example:** `./scripts/18-kind/connect-kind-registry.sh --cluster-name demo-cluster --dry-run`

### `check-kind-registry`

Check that the local registry runs, is reachable from this computer and is wired into the Kind nodes.

Kind is like a practice store built inside a warehouse: small, cheap and safe to experiment in. This script inspects the Kind clusters and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker inspect --type=container <registry-name> --format {{.State.Running}}`
  - `docker port <registry-name>`
  - `curl -sS -o <devnull> -m 5 -w %{http_code} http://localhost:<registry-port>/v2/`
  - `docker network inspect kind --format {{range .Containers}}{{println .Name}}{{end}}`
  - `kind get nodes --name=<cluster-name>`
  - `docker exec <node> test -f /etc/containerd/certs.d/localhost:<registry-port>/hosts.toml`
  - ... and 2 more (see `--help`)
- **Another example:** `./scripts/18-kind/check-kind-registry.sh --cluster-name demo-cluster --output json`

### `check-kind-port-mappings`

Show which ports of a Kind cluster are published on this computer and what to do when none are.

A Kind cluster lives inside Docker, like a shop inside a shopping mall. A port mapping is a door from the street straight into the shop. Doors can only be built when the shop is built. If your cluster has none, you use the mall's side entrance instead: a port-forward.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker ps --filter=label=io.x-k8s.kind.cluster=<cluster-name> --format {{.Names}}: {{.Ports}}`
  - `docker ps --filter=label=io.x-k8s.kind.cluster=<cluster-name> --format {{.Ports}}`
- **Another example:** `./scripts/18-kind/check-kind-port-mappings.sh --cluster-name demo-cluster --output json`

### `check-kind-network`

Inspect the Docker network of Kind and explain which address means what.

Kind is like a practice store built inside a warehouse: small, cheap and safe to experiment in. This script inspects the Kind clusters and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `docker network inspect kind --format {{.Name}}`
  - `docker network inspect kind --format {{range .IPAM.Config}}{{println .Subnet}}{{end}}`
  - `docker network inspect kind --format {{range .Containers}}{{println .Name .IPv4Address}}{{end}}`
  - `docker network inspect kind --format {{range .Containers}}{{println .Name}}{{end}}`
- **Another example:** `./scripts/18-kind/check-kind-network.sh --cluster-name demo-cluster --output json`

## 12. Expected output

| Script | What you should see |
|---|---|
| `check-kind` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `list-kind-clusters` | The requested information on standard output. Progress and hints go to standard error. |
| `get-kind-cluster-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-kind-nodes` | The requested information on standard output. Progress and hints go to standard error. |
| `load-image-into-kind` | The requested information on standard output. Progress and hints go to standard error. |
| `create-local-registry` | The requested information on standard output. Progress and hints go to standard error. |
| `connect-kind-registry` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `check-kind-registry` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-kind-port-mappings` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-kind-network` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/18-kind/get-kind-cluster-status.sh --cluster-name demo-cluster` - Check that a Kind cluster exists, its node containers run and its API server answers.
- `./scripts/18-kind/check-kind-port-mappings.sh --cluster-name demo-cluster` - Show which ports of a Kind cluster are published on this computer and what to do when none are.
- `./scripts/18-kind/check-kind-registry.sh --cluster-name demo-cluster` - Check that the local registry runs, is reachable from this computer and is wired into the Kind nodes.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Building an image and expecting the cluster to find it. | Load it with `load-image-into-kind`, or push it to the local registry. |
| Using the tag `latest`. | With `latest` Kubernetes tries to pull from the internet. Use a real tag such as 1.0.0. |
| Creating the cluster without port mappings. | Then use `port-forward-ingress-gateway`, or recreate the cluster with the cluster file. |
| Too little memory for Docker. | Give Docker more memory, or run the smaller demonstrations one by one. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| Pods show ImagePullBackOff. | `diagnose-image-pull` |
| The browser cannot reach the gateway. | `check-kind-port-mappings` |
| The registry is not reachable from the nodes. | `check-kind-registry` |
| The cluster is slow or pods are evicted. | `get-cluster-capacity` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The cluster file binds the ports to 127.0.0.1, so only your own computer can reach the demonstration.
- A Kind cluster is for learning. Do not put real data or real passwords into it.
- The local registry has no sign-in: keep it on your own computer.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Delete the whole cluster with `kind delete cluster --name demo-cluster`. That removes everything in it.

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo --dry-run` - Remove what the complete demonstration installed - by default only in the demonstration namespace.
- `./scripts/45-cleanup/cleanup-demo-hosts.sh` - Show the hosts-file lines of the demonstration, so that you can remove them yourself (nothing is changed).

## 18. Official links

- <https://kind.sigs.k8s.io/docs/user/configuration/>
- <https://kubernetes.io/docs/tasks/tools/>
- <https://helm.sh/docs/intro/install/>
- <https://kind.sigs.k8s.io/docs/user/quick-start/>
- <https://kind.sigs.k8s.io/docs/user/local-registry/>
- <https://kind.sigs.k8s.io/docs/user/loadbalancer/>

---

Next: [Azure AKS Guide](08-Azure-AKS-Guide.md) - Back to the [list of guides](README.md).
