# Script Reference

> Every script of the toolkit, by category, with its purpose - and how to find the one you need.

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

The toolkit has about a thousand scripts in 49 categories. Each exists three times: `.sh`, `.ps1` and `.bat`. All of them are generated from one description per task in `registry/`.

## 2. Why it matters

Nobody remembers a thousand names. The catalog makes them findable: by category, by words, or in a searchable page that works without the internet.

## 3. How it works

The names follow one pattern: a verb, then the thing - `get-pods`, `install-keycloak`, `diagnose-dns`. `get`, `check`, `describe`, `list`, `diagnose` and `verify` only read. `create`, `install`, `configure`, `enable` change something. `delete`, `uninstall`, `cleanup` remove something and ask first.

The catalog exists as `SCRIPT-INDEX.md`, `.html`, `.json` and `.csv` in the toolkit folder.

## 4. Grocery store analogy

The script index is like the store directory at the entrance: it tells you which aisle has what.

## 5. School analogy

The script index is like the school directory: it tells you which room has what.

## 6. Architecture diagram

**How a script of this toolkit works**

```mermaid
flowchart LR
  U["You"] -->|"Linux, macOS"| SH["task.sh"]
  U -->|"Windows"| BAT["task.bat"]
  BAT --> PS["task.ps1"]
  SH --> LB["lib/bash"]
  PS --> LP["lib/powershell"]
  LB --> T["kubectl, helm, docker, az"]
  LP --> T
  T --> K["Kubernetes cluster"]
  R["registry/*.yaml"] -->|"tools/generate.py"| SH
  R -->|"tools/generate.py"| PS
  R -->|"tools/generate.py"| IDX["SCRIPT-INDEX"]
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- The toolkit folder. No cluster is needed to browse the catalog.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Open `SCRIPT-INDEX.html` in a browser: search box, category filter, platform filter, and a copy button for every example.
2. Or use the terminal: `list-scripts`, `search-scripts`, `get-script-help`.
3. After changing `registry/`, rebuild scripts and catalog with `generate-script-index`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| List the scripts of the toolkit with their purpose - all of them or one category | `./scripts/42-testing/list-scripts.sh --category pods` | `scripts\42-testing\list-scripts.bat --category pods` |
| Find scripts by words in their name or purpose | `./scripts/42-testing/search-scripts.sh --text certificate` | `scripts\42-testing\search-scripts.bat --text certificate` |
| Show the help of any script without knowing its folder | `./scripts/42-testing/get-script-help.sh --name get-pods` | `scripts\42-testing\get-script-help.bat --name get-pods` |
| Regenerate the scripts and the catalog (SCRIPT-INDEX.md, .html, .json, .csv) from the registry | `./scripts/42-testing/generate-script-index.sh --dry-run` | `scripts\42-testing\generate-script-index.bat --dry-run` |
| Check the catalog - every script exists as .sh, .ps1 and .bat, nothing is missing from the catalog, and the files match the registry | `./scripts/42-testing/validate-script-index.sh` | `scripts\42-testing\validate-script-index.bat` |
| Check that every script prints complete help - all sections present - without a cluster, credentials or other tools | `./scripts/42-testing/validate-script-help.sh --category 07-pods` | `scripts\42-testing\validate-script-help.bat --category 07-pods` |
| Check that the Bash and the PowerShell version of every script print exactly the same help | `./scripts/42-testing/validate-script-parity.sh --category 07-pods` | `scripts\42-testing\validate-script-parity.bat --category 07-pods` |

### All categories

| Folder | Topic | Scripts |
|---|---|---|
| [`scripts/00-prerequisites`](../scripts/00-prerequisites/README.md) | Prerequisites and Environment | 28 |
| [`scripts/01-configuration`](../scripts/01-configuration/README.md) | Configuration Profiles | 6 |
| [`scripts/02-cluster`](../scripts/02-cluster/README.md) | Cluster Management | 35 |
| [`scripts/03-contexts`](../scripts/03-contexts/README.md) | Kubernetes Contexts | 7 |
| [`scripts/04-namespaces`](../scripts/04-namespaces/README.md) | Namespace Management | 19 |
| [`scripts/05-nodes`](../scripts/05-nodes/README.md) | Node Management | 27 |
| [`scripts/06-deployments`](../scripts/06-deployments/README.md) | Deployments and Workloads | 36 |
| [`scripts/07-pods`](../scripts/07-pods/README.md) | Pod Management | 36 |
| [`scripts/08-logs`](../scripts/08-logs/README.md) | Logs | 36 |
| [`scripts/09-errors`](../scripts/09-errors/README.md) | Events and Error Analysis | 9 |
| [`scripts/10-services`](../scripts/10-services/README.md) | Services | 16 |
| [`scripts/11-networking`](../scripts/11-networking/README.md) | Networking and Connectivity | 27 |
| [`scripts/12-storage`](../scripts/12-storage/README.md) | Storage | 14 |
| [`scripts/13-configmaps`](../scripts/13-configmaps/README.md) | ConfigMaps | 7 |
| [`scripts/14-secrets`](../scripts/14-secrets/README.md) | Secrets | 10 |
| [`scripts/15-rbac`](../scripts/15-rbac/README.md) | Kubernetes RBAC | 15 |
| [`scripts/16-helm`](../scripts/16-helm/README.md) | Helm | 25 |
| [`scripts/17-docker`](../scripts/17-docker/README.md) | Docker | 15 |
| [`scripts/18-kind`](../scripts/18-kind/README.md) | Kind (local clusters) | 11 |
| [`scripts/19-azure-aks`](../scripts/19-azure-aks/README.md) | Azure AKS | 47 |
| [`scripts/20-istio`](../scripts/20-istio/README.md) | Istio (installation and management) | 39 |
| [`scripts/21-istio-routing`](../scripts/21-istio-routing/README.md) | Istio gateway and traffic management | 36 |
| [`scripts/22-istio-security`](../scripts/22-istio-security/README.md) | Istio JWT validation and authorization policies | 22 |
| [`scripts/23-mtls`](../scripts/23-mtls/README.md) | Mutual TLS (Istio-managed and Java-managed) | 28 |
| [`scripts/24-keycloak`](../scripts/24-keycloak/README.md) | Keycloak (installation and operation) | 25 |
| [`scripts/25-keycloak-realms`](../scripts/25-keycloak-realms/README.md) | Keycloak realms, roles and groups | 18 |
| [`scripts/26-keycloak-clients`](../scripts/26-keycloak-clients/README.md) | Keycloak clients, scopes and mappers | 11 |
| [`scripts/27-keycloak-users`](../scripts/27-keycloak-users/README.md) | Keycloak users, passwords and sessions | 12 |
| [`scripts/28-postgresql`](../scripts/28-postgresql/README.md) | PostgreSQL (database for Keycloak) | 21 |
| [`scripts/29-java-build`](../scripts/29-java-build/README.md) | Java Build | 13 |
| [`scripts/30-java-deploy`](../scripts/30-java-deploy/README.md) | Java Deployment | 18 |
| [`scripts/31-sso`](../scripts/31-sso/README.md) | Single Sign-On | 27 |
| [`scripts/32-keda`](../scripts/32-keda/README.md) | KEDA (event-driven autoscaling) | 30 |
| [`scripts/33-autoscaling`](../scripts/33-autoscaling/README.md) | Autoscaling and load tests | 22 |
| [`scripts/34-prometheus`](../scripts/34-prometheus/README.md) | Prometheus monitoring | 23 |
| [`scripts/35-grafana`](../scripts/35-grafana/README.md) | Grafana dashboards | 9 |
| [`scripts/36-kiali`](../scripts/36-kiali/README.md) | Kiali (service mesh console) | 6 |
| [`scripts/37-tracing`](../scripts/37-tracing/README.md) | Distributed tracing (Jaeger and OpenTelemetry) | 11 |
| [`scripts/38-certificates`](../scripts/38-certificates/README.md) | Certificates and cert-manager | 19 |
| [`scripts/39-backup`](../scripts/39-backup/README.md) | Backup | 14 |
| [`scripts/40-restore`](../scripts/40-restore/README.md) | Restore | 13 |
| [`scripts/41-security`](../scripts/41-security/README.md) | Security Checks | 12 |
| [`scripts/42-testing`](../scripts/42-testing/README.md) | Testing and Script Catalog | 19 |
| [`scripts/43-troubleshooting`](../scripts/43-troubleshooting/README.md) | Troubleshooting | 41 |
| [`scripts/44-reporting`](../scripts/44-reporting/README.md) | Reports | 11 |
| [`scripts/45-cleanup`](../scripts/45-cleanup/README.md) | Cleanup | 5 |
| [`scripts/46-demos`](../scripts/46-demos/README.md) | Demonstrations | 10 |
| [`scripts/47-airgap`](../scripts/47-airgap/README.md) | Air-Gapped Installation | 17 |
| [`scripts/48-optional-components`](../scripts/48-optional-components/README.md) | Optional components | 71 |
| [`scripts/49-image-upgrades`](../scripts/49-image-upgrades/README.md) | Image List and Upgrades | 13 |

Total: 1042 scripts in 50 categories, each as `.sh` (Linux, macOS), `.ps1` and `.bat` (Windows).

### 00-prerequisites - Prerequisites and Environment

| Script | Kind | Purpose |
|---|---|---|
| `check-prerequisites` | local | Check the required tools, their versions and (optionally) access to the cluster. |
| `check-operating-system` | local | Show the operating system, CPU architecture and shell, and say whether the combination is supported. |
| `check-powershell` | local | Check the PowerShell version available on this computer (needed for the Windows scripts). |
| `check-kubeconfig` | local | Check that a kubeconfig exists, is readable and has a usable current context. |
| `check-cluster-access` | read | Check that the cluster answers, who you are signed in as, and that basic reads work. |
| `check-required-permissions` | read | Check whether your account has the permissions the toolkit needs for a chosen level of work. |
| `check-internet-connectivity` | local | Check that this computer can reach the public registries and chart repositories the toolkit uses. |
| `check-registry-access` | local | Check that a container registry answers on its /v2/ endpoint. |
| `check-available-memory` | local | Check that this computer has enough free memory for local clusters and Java builds. |
| `check-available-disk` | local | Check that the disk holding a folder has enough free space. |
| `check-version-compatibility` | read | Check that the installed tools and the cluster fit the pinned, tested versions. |
| `get-tool-versions` | local | List every tool the toolkit can use, with installed version, minimum version and status. |
| `generate-prerequisite-report` | local | Write a full report of tools, versions, system resources and cluster access. |
| `install-local-tool` | local | Show the official installation commands for a tool, or run the package manager after you confirm. |
| `check-kubectl` | local | Check that kubectl is installed and new enough. |
| `check-helm` | local | Check that Helm is installed and new enough. |
| `check-docker` | local | Check that Docker is installed and new enough. |
| `check-kind` | local | Check that Kind is installed and new enough. |
| `check-azure-cli` | local | Check that Azure CLI is installed and new enough. |
| `check-kubelogin` | local | Check that kubelogin is installed and new enough. |
| `check-istioctl` | local | Check that istioctl is installed and new enough. |
| `check-java` | local | Check that Java is installed and new enough. |
| `check-maven` | local | Check that Maven is installed and new enough. |
| `check-openssl` | local | Check that OpenSSL is installed and new enough. |
| `check-jq` | local | Check that jq is installed and new enough. |
| `check-yq` | local | Check that yq is installed and new enough. |
| `check-curl` | local | Check that curl is installed and new enough. |
| `check-git` | local | Check that Git is installed and new enough. |

### 01-configuration - Configuration Profiles

| Script | Kind | Purpose |
|---|---|---|
| `list-config-profiles` | local | List the configuration profiles and show which one is active. |
| `initialize-config` | local | Create your own profile files (config/NAME.env) from the examples. |
| `select-config-profile` | local | Remember a profile as the default for later commands on this computer. |
| `display-config` | local | Show every effective setting with its value and where the value came from. |
| `get-config-value` | local | Print the effective value of one configuration key. |
| `validate-config` | local | Check the effective configuration for missing or invalid values. |

### 02-cluster - Cluster Management

| Script | Kind | Purpose |
|---|---|---|
| `get-cluster-status` | read | Show a one-screen summary of the cluster (version, nodes, workloads, pods and warnings). |
| `get-cluster-info` | read | Show the addresses of the control plane and core services. |
| `get-cluster-version` | read | Show the kubectl client version and the cluster (server) version. |
| `get-cluster-health` | read | Check the health endpoints of the API server, the nodes and the core add-ons. |
| `get-cluster-capacity` | read | List CPU, memory and pod capacity of every node, and what is left for workloads. |
| `get-cluster-usage` | read | Show current CPU and memory use of every node. |
| `get-cluster-endpoints` | read | Show the API server address and the endpoints behind the built-in kubernetes Service. |
| `get-cluster-events` | read | List recent events from every namespace, oldest first. |
| `get-cluster-errors` | read | List Warning events and containers in an error state across the whole cluster. |
| `get-cluster-warnings` | read | List Warning events from every namespace, oldest first. |
| `get-cluster-resources` | read | Count the main kinds of resources in the cluster. |
| `get-cluster-api-resources` | read | List every resource type the cluster serves (built-in and custom). |
| `get-cluster-api-versions` | read | List the API groups and versions the cluster serves. |
| `get-cluster-crds` | read | List the CustomResourceDefinitions installed in the cluster. |
| `get-cluster-addons` | read | List the system add-ons running in kube-system and say which platform components are present. |
| `get-cluster-dns-status` | read | Check the cluster DNS deployment, its Service and its endpoints. |
| `get-cluster-metrics` | read | Show whether the metrics API works and the current use of nodes. |
| `get-cluster-resource-quotas` | read | List ResourceQuotas in every namespace with their limits and current use. |
| `get-cluster-limit-ranges` | read | List LimitRanges in every namespace (default requests and limits for containers). |
| `get-cluster-pod-capacity` | read | Show how many pods each node can hold. |
| `get-cluster-network-info` | read | Show what can be read about the cluster network (DNS, pod ranges, network plugin). |
| `get-cluster-storage-info` | read | Show storage classes, CSI drivers and the state of persistent volumes. |
| `get-cluster-security-summary` | read | Summarise cluster-wide security settings that can be read through the API. |
| `get-cluster-inventory` | read | List every workload controller in the cluster with replicas and images. |
| `get-control-plane-status` | read | Show what can be seen of the control plane and say clearly when the platform manages it. |
| `check-api-server` | read | Check that the Kubernetes API server is reachable, ready and answering requests. |
| `check-scheduler` | read | Check that a scheduler is active by looking at its leader lease and at unscheduled pods. |
| `check-controller-manager` | read | Check that the controller manager is active by looking at its leader lease. |
| `check-etcd-status` | read | Check etcd health through the API server, and directly only where the platform allows it. |
| `check-core-dns` | read | Check that CoreDNS is running and that its Service has endpoints. |
| `check-metrics-server` | read | Check that the resource metrics API (Metrics Server) is installed and answering. |
| `check-cluster-connectivity` | read | Check the network path from this computer to the API server, step by step. |
| `check-cluster-permissions` | read | Check which cluster-wide reads your account may perform. |
| `watch-cluster-health` | read | Refresh a list of nodes and of pods that are not healthy until Ctrl+C or the time limit. |
| `generate-cluster-report` | read | Write a full cluster health report (version, nodes, workloads, storage, events and platform components). |

### 03-contexts - Kubernetes Contexts

| Script | Kind | Purpose |
|---|---|---|
| `get-current-context` | local | Print the context that toolkit scripts will use right now. |
| `list-contexts` | local | List every context in the kubeconfig and mark the current one. |
| `describe-context` | local | Show the cluster address, user and sign-in method of one context, without secrets. |
| `switch-context` | local | Change the current context of your kubeconfig. |
| `validate-context` | read | Check that a context exists, reaches its cluster and can sign in. |
| `backup-kubeconfig` | local | Copy your kubeconfig file(s) to a backup folder with owner-only permissions. |
| `list-clusters` | local | List the clusters defined in the kubeconfig with their API server addresses. |

### 04-namespaces - Namespace Management

| Script | Kind | Purpose |
|---|---|---|
| `list-namespaces` | read | List namespaces with status, Istio injection label, Pod Security level and age. |
| `get-current-namespace` | local | Print the namespace that toolkit scripts will use when you do not pass --namespace. |
| `create-namespace` | change | Create a namespace, optionally with Istio injection and a Pod Security level. |
| `delete-namespace` | destroy | Delete a namespace and everything in it, after an explicit confirmation. |
| `switch-namespace` | local | Change the default namespace of a kubeconfig context. |
| `describe-namespace` | read | Print the kubectl description of a namespace, including quotas and limit ranges. |
| `get-namespace-status` | read | Summarise one namespace (phase, labels, workloads, pods by state and warnings). |
| `get-namespace-resources` | read | List the workloads, services, configuration and storage objects in a namespace. |
| `get-namespace-events` | read | List the events of one namespace, oldest first. |
| `get-namespace-errors` | read | Show the warning events and failing containers of one namespace. |
| `get-namespace-usage` | read | Show current CPU and memory use of the pods in a namespace. |
| `label-namespace` | change | Add or change labels on a namespace. |
| `remove-namespace-label` | change | Remove a label from a namespace. |
| `set-namespace-quota` | change | Create or update a ResourceQuota that caps what a namespace may use. |
| `get-namespace-quota` | read | Show the ResourceQuotas of a namespace with limits and current use. |
| `set-namespace-limit-range` | change | Create or update a LimitRange that gives containers default CPU and memory requests and limits. |
| `enable-istio-injection` | change | Label a namespace so that new pods get an Istio sidecar. |
| `disable-istio-injection` | change | Remove the Istio injection labels from a namespace. |
| `check-istio-injection` | read | Check whether a namespace is labelled for Istio injection and which pods really have a sidecar. |

### 05-nodes - Node Management

| Script | Kind | Purpose |
|---|---|---|
| `get-nodes` | read | List nodes with status, roles, version, address, CPU and memory. |
| `get-node-details` | read | Show identity, system software, capacity and addresses of one node. |
| `describe-node` | read | Print the full kubectl description of one node (conditions, capacity, pods and events). |
| `get-node-status` | read | Show whether nodes are Ready and schedulable, with their conditions. |
| `get-node-capacity` | read | Show the capacity of nodes and how much of it pods may use. |
| `get-node-usage` | read | Show current CPU and memory use of nodes. |
| `get-node-cpu` | read | List nodes sorted by current CPU use, highest first. |
| `get-node-memory` | read | List nodes sorted by current memory use, highest first. |
| `get-node-pods` | read | List the pods that run on one node. |
| `get-node-events` | read | List the events recorded for one node. |
| `get-node-errors` | read | Show unhealthy conditions and warning events of one node. |
| `get-node-labels` | read | List the labels of one node. |
| `get-node-taints` | read | List the taints of nodes (marks that keep ordinary pods away). |
| `get-node-conditions` | read | Show every condition of one node with reason, message and last change. |
| `get-node-pressure` | read | Show whether nodes are short of memory, disk space or process IDs. |
| `get-node-versions` | read | List the kubelet, container runtime, kernel and operating system versions of every node. |
| `get-not-ready-nodes` | read | List nodes that are not Ready or are cordoned. |
| `check-node-network` | read | Check the network-related state of one node (addresses, pod range, NetworkUnavailable condition). |
| `check-node-storage` | read | Check the disk state of one node (DiskPressure condition and ephemeral storage). |
| `label-node` | change | Add or change labels on a node. |
| `remove-node-label` | change | Remove a label from a node. |
| `taint-node` | change | Add a taint to a node so that only pods that tolerate it are scheduled there. |
| `remove-node-taint` | change | Remove a taint from a node. |
| `cordon-node` | change | Mark a node unschedulable so that no new pods are placed on it. |
| `uncordon-node` | change | Mark a node schedulable again after maintenance. |
| `drain-node` | destroy | Safely move pods off a node for maintenance, respecting PodDisruptionBudgets. |
| `watch-nodes` | read | Refresh the node list every few seconds until Ctrl+C or the time limit. |

### 06-deployments - Deployments and Workloads

| Script | Kind | Purpose |
|---|---|---|
| `get-deployments` | read | List Deployments with ready replicas, age and images. |
| `get-deployment-status` | read | Show the replica counts, rollout conditions and strategy of one Deployment. |
| `describe-deployment` | read | Print the full kubectl description of one Deployment, including events. |
| `get-deployment-images` | read | List the container images that Deployments are set to run. |
| `get-deployment-replicas` | read | Show desired, updated, ready and available replica counts of Deployments. |
| `get-deployment-history` | read | Show the rollout history (revisions) of one Deployment. |
| `get-deployment-events` | read | List the events recorded for one Deployment. |
| `get-deployment-errors` | read | Show what is wrong with one Deployment (rollout conditions, missing replicas, failing pods, warnings). |
| `get-deployment-yaml` | read | Print the live YAML of one Deployment. |
| `create-deployment` | change | Create or update a Deployment from command-line options, with safe defaults. |
| `apply-deployment` | change | Apply a Deployment manifest file (create or update), with a server-side dry run on request. |
| `update-deployment-image` | change | Change the image of one container of a Deployment and start a rolling update. |
| `restart-deployment` | change | Restart every pod of a Deployment one after another (rolling restart). |
| `scale-deployment` | change | Set the number of replicas of a Deployment. |
| `pause-deployment` | change | Pause rollouts of a Deployment so that several changes can be made before pods are replaced. |
| `resume-deployment` | change | Resume rollouts of a paused Deployment. |
| `rollback-deployment` | change | Return a Deployment to its previous revision (or to a chosen one). |
| `delete-deployment` | destroy | Delete a Deployment and its pods after confirmation. |
| `wait-for-deployment` | read | Wait until a Deployment has finished rolling out, up to the time limit. |
| `watch-deployment` | read | Refresh the status of Deployments every few seconds until Ctrl+C or the time limit. |
| `check-deployment-readiness` | read | Check that a Deployment has readiness probes and that all of its replicas are Ready. |
| `check-deployment-liveness` | read | Check that a Deployment has liveness probes and that its containers are not being restarted. |
| `check-deployment-resources` | read | Check that every container of a Deployment declares CPU and memory requests and a memory limit. |
| `get-replicasets` | read | List ReplicaSets with desired, current and ready pods and the Deployment that owns them. |
| `get-statefulsets` | read | List StatefulSets with ready replicas, service name and age. |
| `get-daemonsets` | read | List DaemonSets with desired, ready and available pods. |
| `get-jobs` | read | List Jobs with completions, state and duration. |
| `get-cronjobs` | read | List CronJobs with schedule, suspension state and last run. |
| `create-job` | change | Create a one-off Job that runs a container to completion. |
| `run-cronjob` | change | Start a Job right now from the template of a CronJob. |
| `suspend-cronjob` | change | Stop a CronJob from starting new runs, without deleting it. |
| `resume-cronjob` | change | Let a suspended CronJob start runs again on its schedule. |
| `get-failed-jobs` | read | List Jobs that have failed pods or a Failed condition. |
| `get-pod-disruption-budgets` | read | List PodDisruptionBudgets and how many pods may be disrupted right now. |
| `restart-statefulset` | change | Restart every pod of a StatefulSet one after another (rolling restart). |
| `restart-daemonset` | change | Restart every pod of a DaemonSet one after another (rolling restart). |

### 07-pods - Pod Management

| Script | Kind | Purpose |
|---|---|---|
| `get-pods` | read | List pods with readiness, status, restarts, node and age. |
| `get-pod-status` | read | Show the phase, conditions and container states of one pod. |
| `get-pod-details` | read | Show identity, ownership, scheduling and network details of one pod. |
| `describe-pod` | read | Print the full kubectl description of one pod, including recent events. |
| `get-pod-yaml` | read | Print the live YAML of one pod. |
| `get-pod-containers` | read | List the containers of pods with their image, readiness, restarts and state. |
| `get-pod-images` | read | List the container images (and resolved image IDs) that pods are running. |
| `get-pod-ip` | read | Show the pod IP and host IP of pods. |
| `get-pod-node` | read | Show which node each pod is running on. |
| `get-pod-ports` | read | List the container ports that pods declare. |
| `get-pod-restarts` | read | List containers that have restarted, with the reason of the last termination. |
| `get-pod-resource-usage` | read | Show current CPU and memory use of pods and their containers. |
| `get-pod-cpu` | read | List pods sorted by current CPU use, highest first. |
| `get-pod-memory` | read | List pods sorted by current memory use, highest first. |
| `get-pod-events` | read | List the events recorded for one pod, oldest first. |
| `get-pod-errors` | read | List containers that are waiting or terminated with an error, with reason and message. |
| `get-pod-conditions` | read | Show the conditions of one pod (PodScheduled, Initialized, ContainersReady, Ready). |
| `get-pod-probes` | read | Show the startup, readiness and liveness probes of each container. |
| `get-pod-security-context` | read | Show the security settings of a pod and its containers. |
| `get-pod-service-account` | read | Show the service account of pods and whether its token is mounted. |
| `get-pod-volume-mounts` | read | List where each container mounts its volumes, and the kind of each volume. |
| `get-running-pods` | read | List pods whose phase is Running. |
| `get-pending-pods` | read | List pods that are stuck in Pending (not scheduled or still starting). |
| `get-failed-pods` | read | List pods whose phase is Failed (all containers stopped, at least one with an error). |
| `get-terminating-pods` | read | List pods that are being deleted and have not finished terminating. |
| `get-crashloop-pods` | read | List containers that are in CrashLoopBackOff. |
| `get-image-pull-errors` | read | List containers that cannot pull their image (ImagePullBackOff, ErrImagePull, InvalidImageName). |
| `get-oom-killed-pods` | read | List containers that were stopped because they used more memory than their limit (OOMKilled). |
| `get-unhealthy-pods` | read | List pods that are not healthy (not Running or Succeeded, or Running but not Ready). |
| `wait-for-pod` | read | Wait until a pod is Ready (or another condition holds), up to the time limit. |
| `watch-pods` | read | Refresh the pod list every few seconds until Ctrl+C or the time limit. |
| `exec-pod` | change | Run a command inside a container of a pod (interactive shell with --tty). |
| `port-forward-pod` | read | Open a temporary tunnel from a local port to a port of one pod. |
| `copy-file-to-pod` | change | Copy a local file into a container of a pod. |
| `copy-file-from-pod` | read | Copy a file from a container of a pod to this computer. |
| `delete-pod` | destroy | Delete one pod after confirmation; its controller normally starts a replacement. |

### 08-logs - Logs

| Script | Kind | Purpose |
|---|---|---|
| `get-pod-logs` | read | Print the logs of one pod. |
| `get-container-logs` | read | Print the logs of one named container of a pod. |
| `get-previous-logs` | read | Print the logs of the previous run of a container, from before it last restarted. |
| `get-deployment-logs` | read | Print the logs of every pod of a Deployment, each line prefixed with its pod. |
| `get-namespace-logs` | read | Print recent logs of every pod in a namespace, each line prefixed with its pod. |
| `get-service-logs` | read | Print the logs of the pods behind a Service. |
| `get-job-logs` | read | Print the logs of the pods that a Job started. |
| `get-init-container-logs` | read | Print the logs of the init containers of a pod. |
| `get-istio-proxy-logs` | read | Print the logs of the Istio sidecar (istio-proxy) of a pod. |
| `get-keycloak-logs` | read | Print the logs of the Keycloak pods. |
| `get-postgres-logs` | read | Print the logs of the PostgreSQL pods. |
| `get-keda-logs` | read | Print the logs of the KEDA operator, metrics server or admission webhooks. |
| `get-ingress-logs` | read | Print the logs of the Istio ingress gateway pods. |
| `get-java-logs` | read | Print the logs of one of the Java demonstration applications. |
| `search-logs` | read | Search the logs of a pod, of pods matching a label selector, or of a whole namespace. |
| `filter-logs` | read | Filter cluster logs or a saved log file by text, excluded text and log level. |
| `follow-logs` | read | Stream new log lines of a pod or of pods matching a selector until Ctrl+C or the time limit. |
| `export-logs` | local | Save the logs of pods to files, one file per pod, for an incident record or a support case. |
| `get-prometheus-logs` | read | Print the logs of Prometheus. |
| `get-grafana-logs` | read | Print the logs of Grafana. |
| `get-kiali-logs` | read | Print the logs of Kiali. |
| `get-jaeger-logs` | read | Print the logs of Jaeger. |
| `get-cert-manager-logs` | read | Print the logs of cert-manager (controller, webhook and cainjector). |
| `get-opentelemetry-logs` | read | Print the logs of the OpenTelemetry Operator. |
| `get-rabbitmq-logs` | read | Print the logs of the demonstration RabbitMQ. |
| `get-redis-logs` | read | Print the logs of the demonstration Redis. |
| `get-external-secrets-logs` | read | Print the logs of the External Secrets Operator. |
| `get-keyvault-csi-provider-logs` | read | Print the logs of the Azure Key Vault CSI provider. |
| `get-keda-http-addon-logs` | read | Print the logs of the KEDA HTTP add-on. |
| `get-strimzi-logs` | read | Print the logs of the Strimzi operator. |
| `get-loki-logs` | read | Print the logs of Loki. |
| `get-tempo-logs` | read | Print the logs of Tempo. |
| `get-argocd-logs` | read | Print the logs of Argo CD. |
| `get-jenkins-logs` | read | Print the logs of Jenkins. |
| `get-opensearch-logs` | read | Print the logs of OpenSearch. |
| `get-openldap-logs` | read | Print the logs of OpenLDAP. |

### 09-errors - Events and Error Analysis

| Script | Kind | Purpose |
|---|---|---|
| `get-warning-events` | read | List Warning events, newest last, optionally only those of the last minutes or hours. |
| `get-failed-events` | read | List events that report a failure (Failed..., BackOff, Unhealthy, Evicted and similar). |
| `get-recent-errors` | read | Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts). |
| `get-application-errors` | read | Print the error lines from the logs of an application's pods. |
| `get-restart-history` | read | List containers that restarted, with the reason, exit code and time of the last termination. |
| `get-termination-reasons` | read | List why containers stopped (reason, exit code, signal and message), for current and previous terminations. |
| `export-events` | local | Save the events of a namespace (or of all namespaces) to a file for an incident record. |
| `summarize-errors` | read | Count the well-known problems found in events and container states, or list every problem the toolkit can recognise. |
| `generate-error-report` | read | Produce a report that explains every well-known problem found in a namespace (evidence, causes, checks and fixes). |

### 10-services - Services

| Script | Kind | Purpose |
|---|---|---|
| `get-services` | read | List Services with type, addresses, ports and pod selector. |
| `get-service-status` | read | Check that a Service exists, selects pods and has ready endpoints. |
| `describe-service` | read | Print the full kubectl description of one Service, including events. |
| `get-service-endpoints` | read | List the pod addresses behind Services and whether each one is ready. |
| `get-endpoint-slices` | read | List EndpointSlices with their Service, address type, ports and endpoint count. |
| `get-service-selectors` | read | Show which pod labels Services select, or list the pods one Service selects. |
| `get-service-ports` | read | List the ports of Services (name, port, target port, node port, protocol). |
| `get-service-external-ip` | read | List Services that are reachable from outside the cluster and their external addresses. |
| `get-service-dns` | read | Show the DNS names under which a Service can be reached from inside the cluster. |
| `update-service` | change | Change the type, pod selector, labels or annotations of a Service. |
| `delete-service` | destroy | Delete a Service after confirmation; the pods behind it keep running. |
| `port-forward-service` | read | Open a temporary tunnel from a local port to a port of a Service. |
| `create-clusterip-service` | change | Create or update an internal (ClusterIP) Service for a set of pods. |
| `create-headless-service` | change | Create or update a headless Service for a set of pods. |
| `create-nodeport-service` | change | Create or update a NodePort Service for a set of pods. |
| `create-loadbalancer-service` | change | Create or update a LoadBalancer Service for a set of pods. |

### 11-networking - Networking and Connectivity

| Script | Kind | Purpose |
|---|---|---|
| `get-ingress` | read | List Ingress objects with class, hosts, address and TLS secrets. |
| `describe-ingress` | read | Print the full kubectl description of one Ingress, including backends and events. |
| `get-ingress-classes` | read | List IngressClasses and which one is the default. |
| `get-gateway-classes` | read | List Gateway API GatewayClasses and whether their controller accepted them. |
| `get-gateways` | read | List Gateway API Gateways with class, addresses, listeners and status. |
| `get-http-routes` | read | List Gateway API HTTPRoutes with hostnames, parent gateways and backends. |
| `get-network-policies` | read | List NetworkPolicies with the pods they select and how many rules they have. |
| `create-network-policy` | change | Create or update a NetworkPolicy from a well-known pattern (default deny, allow from a namespace, allow DNS ...). |
| `apply-network-policy` | change | Apply a NetworkPolicy manifest file, with a server-side dry run on request. |
| `delete-network-policy` | destroy | Delete a NetworkPolicy after confirmation. |
| `check-network-policy` | read | Check which NetworkPolicies exist in a namespace, whether a default-deny is in place and which policies select one pod. |
| `get-network-summary` | read | Summarise the networking objects of a namespace or of the whole cluster. |
| `check-service-connectivity` | read | Test from inside the cluster that a Service name resolves, its port accepts connections and it answers HTTP. |
| `check-pod-connectivity` | read | Test from one pod whether a TCP port of another pod (or of an IP address) accepts connections. |
| `check-dns-resolution` | read | Test from inside the cluster that DNS names resolve (all four forms of a Service name, or any host name). |
| `check-http-endpoint` | read | Request an HTTP or HTTPS URL, from this computer or from a test pod, and compare the status code with what you expect. |
| `check-https-endpoint` | read | Check that an HTTPS URL completes a TLS handshake with a trusted certificate and answers. |
| `check-tcp-port` | read | Check whether a TCP port accepts connections, from this computer or from a test pod. |
| `check-service-routing` | read | Follow the chain Service -> selector -> endpoints -> pod ports and show where it breaks. |
| `check-loadbalancer-status` | read | Check that LoadBalancer Services received an external address and show related events. |
| `deploy-java-test-client` | change | Start the Java service client as a temporary test pod that calls an API from inside the cluster. |
| `delete-test-pod` | destroy | Delete the toolkit's diagnostic test pods (one by name, or all of them in the namespace). |
| `deploy-curl-test-pod` | change | Start a small temporary pod with curl, nc and nslookup to test from inside the cluster. |
| `deploy-dns-test-pod` | change | Start a small temporary pod with nslookup, wget and nc (BusyBox) to test from inside the cluster. |
| `deploy-network-test-pod` | change | Start a small temporary pod with dig, curl, nc, traceroute, openssl and many more (netshoot) to test from inside the cluster. |
| `deploy-mesh-test-pod` | change | Start a small temporary pod with curl plus an Istio sidecar to test from inside the cluster. |
| `deploy-nonmesh-test-pod` | change | Start a small temporary pod with curl WITHOUT an Istio sidecar to test from inside the cluster. |

### 12-storage - Storage

| Script | Kind | Purpose |
|---|---|---|
| `get-storage-classes` | read | List StorageClasses with provisioner, reclaim policy and which one is the default. |
| `get-persistent-volumes` | read | List PersistentVolumes with capacity, reclaim policy, status and the claim that uses them. |
| `get-persistent-volume-claims` | read | List PersistentVolumeClaims with status, bound volume, size and storage class. |
| `describe-persistent-volume` | read | Print the full kubectl description of one PersistentVolume. |
| `describe-persistent-volume-claim` | read | Print the full kubectl description of one PersistentVolumeClaim, including events and the pods that use it. |
| `create-persistent-volume-claim` | change | Create or update a PersistentVolumeClaim (a request for a disk). |
| `expand-persistent-volume-claim` | change | Increase the size of a PersistentVolumeClaim (shrinking is not possible). |
| `delete-persistent-volume-claim` | destroy | Delete a PersistentVolumeClaim after an explicit confirmation; this can destroy the stored data. |
| `get-unbound-volumes` | read | List PersistentVolumeClaims and PersistentVolumes that are not Bound (Pending, Lost, Available, Released, Failed). |
| `check-volume-mounts` | read | Check that the claims pods want to mount exist and are bound, and show mount errors from recent events. |
| `check-storage-capacity` | read | Check that a default StorageClass exists, that claims are provisioned and that nodes are not short of disk. |
| `get-volume-snapshots` | read | List VolumeSnapshots, after checking that the cluster supports snapshots. |
| `create-volume-snapshot` | change | Create a VolumeSnapshot of a PersistentVolumeClaim, after checking that the cluster supports snapshots. |
| `restore-volume-snapshot` | change | Create a NEW PersistentVolumeClaim from a VolumeSnapshot (the original claim is not touched). |

### 13-configmaps - ConfigMaps

| Script | Kind | Purpose |
|---|---|---|
| `get-configmaps` | read | List ConfigMaps with the names of their keys. |
| `describe-configmap` | read | Show the keys and values of one ConfigMap. |
| `create-configmap` | change | Create or update a ConfigMap from KEY=VALUE pairs given on the command line. |
| `create-configmap-from-file` | change | Create or update a ConfigMap from files (one key per file) or from an env file of KEY=VALUE lines. |
| `update-configmap` | change | Set or remove individual keys of an existing ConfigMap without touching the other keys. |
| `export-configmap` | local | Save one ConfigMap as a clean YAML file that can be applied to another namespace or cluster. |
| `delete-configmap` | destroy | Delete a ConfigMap after confirmation, warning when pods still use it. |

### 14-secrets - Secrets

| Script | Kind | Purpose |
|---|---|---|
| `get-secrets` | read | List Secrets with type, key names and age (values are never shown). |
| `get-secret-metadata` | read | Show the type, labels, owner and key names of one Secret (values are never shown). |
| `get-secret-keys` | read | List the keys of one Secret with the size of each value in bytes (values are never shown). |
| `check-secret-exists` | read | Check that a Secret exists and holds the keys an application needs, without reading the values. |
| `create-secret-from-file` | change | Create or update a Secret from files; each file becomes one key and its content is never shown. |
| `create-secret-from-env` | change | Create or update a Secret from an env file or from environment variables, so values never appear on the command line. |
| `create-tls-secret` | change | Create or update a TLS Secret from a certificate file and a private key file. |
| `create-registry-secret` | change | Create or update an image pull Secret for a private container registry, without exposing the password. |
| `rotate-secret` | change | Replace the value of one key of a Secret with a new value from a file, a hidden prompt or a random generator. |
| `delete-secret` | destroy | Delete a Secret after an explicit confirmation, warning when pods still use it. |

### 15-rbac - Kubernetes RBAC

| Script | Kind | Purpose |
|---|---|---|
| `get-service-accounts` | read | List ServiceAccounts with their image pull secrets and token automount setting. |
| `create-service-account` | change | Create or update a ServiceAccount. |
| `get-roles` | read | List Roles of a namespace, or show the rules of one Role. |
| `get-cluster-roles` | read | List ClusterRoles (without the built-in 'system:' roles by default), or show the rules of one. |
| `get-role-bindings` | read | List RoleBindings with the role they grant and the users, groups and service accounts that receive it. |
| `get-cluster-role-bindings` | read | List ClusterRoleBindings (without the built-in 'system:' bindings by default) and their subjects. |
| `create-role` | change | Create or update a Role that allows chosen verbs on chosen resources in one namespace. |
| `create-role-binding` | change | Give a Role (or a ClusterRole, limited to one namespace) to users, groups or service accounts. |
| `create-cluster-role` | change | Create or update a ClusterRole (cluster-wide job description). |
| `create-cluster-role-binding` | destroy | Give a ClusterRole to users, groups or service accounts for the WHOLE cluster. |
| `apply-rbac-persona` | change | Install one of the toolkit's ready-made least-privilege Roles into a namespace. |
| `check-user-permission` | read | Ask the cluster whether a user (optionally with groups) may perform one action. |
| `check-service-account-permission` | read | Ask the cluster whether a service account may perform one action. |
| `check-current-user` | read | Show who the cluster thinks you are and what you may do. |
| `get-effective-permissions` | read | List everything you (or an impersonated user or service account) may do in a namespace. |

### 16-helm - Helm

| Script | Kind | Purpose |
|---|---|---|
| `get-helm-version` | local | Show the installed Helm version and whether it is Helm 3 or Helm 4. |
| `list-helm-repositories` | local | List the chart repositories configured on this computer. |
| `add-helm-repository` | local | Add a chart repository to this computer (or refresh its address). |
| `update-helm-repositories` | local | Download the newest chart lists of the configured repositories. |
| `remove-helm-repository` | local | Remove a chart repository from this computer. |
| `search-helm-chart` | local | Search the configured repositories (or Artifact Hub) for a chart. |
| `get-helm-chart-versions` | local | List the available versions of one chart, newest first. |
| `download-helm-chart` | local | Download one pinned chart version as a .tgz file (for review or for air-gapped use). |
| `get-helm-default-values` | local | Print the default values of a chart (the settings you can override). |
| `lint-helm-chart` | local | Check a local chart for mistakes (helm lint), optionally with values files. |
| `template-helm-chart` | local | Render a chart to plain Kubernetes manifests on this computer, without installing anything. |
| `validate-helm-chart` | read | Lint a chart, render it and ask the API server to validate the result (server-side dry run). |
| `package-helm-chart` | local | Package a local chart folder into a versioned .tgz file. |
| `list-helm-releases` | read | List Helm releases with status, chart and app version, including failed and pending ones. |
| `get-helm-release-status` | read | Show the status, revision, last deployment time and notes of one release. |
| `get-helm-release-values` | read | Print the values a release was installed with; password-like values are hidden. |
| `get-helm-release-manifest` | read | Print the Kubernetes manifests a release installed; values of Secret objects are hidden. |
| `get-helm-release-history` | read | Show the revisions of a release with status, chart version and description. |
| `diff-helm-release` | read | Show what an install or upgrade would change in the cluster, without changing anything. |
| `install-helm-chart` | change | Install a chart as a release (or upgrade it when it already exists), pinned and with a wait. |
| `upgrade-helm-chart` | change | Upgrade an existing release to a new chart version or new values, pinned and with a wait. |
| `rollback-helm-release` | change | Return a release to its previous revision (or to a chosen one). |
| `uninstall-helm-release` | destroy | Remove a release and the objects it installed, after confirmation. |
| `test-helm-release` | change | Run the test hooks of a release (the pods in the chart's tests folder). |
| `check-helm-errors` | read | Find releases that are failed or stuck and explain how to recover. |

### 17-docker - Docker

| Script | Kind | Purpose |
|---|---|---|
| `get-docker-status` | local | Check that Docker is installed, that its engine is running and how much CPU and memory it has. |
| `get-docker-version` | local | Show the versions of the Docker client, the Docker engine and the Buildx plugin. |
| `get-docker-images` | local | List the container images stored on this computer. |
| `get-docker-containers` | local | List Docker containers with image, status and published ports. |
| `get-docker-networks` | local | List Docker networks, or show which containers are attached to one network. |
| `get-docker-disk-usage` | local | Show how much disk space images, containers, volumes and the build cache use. |
| `build-docker-image` | local | Build a container image from a Dockerfile for the architecture of this computer. |
| `build-multiarch-image` | local | Build one image for several CPU architectures with Docker Buildx and push it or save it as an archive. |
| `tag-docker-image` | local | Give an existing local image an additional name (for example the name of your registry). |
| `push-docker-image` | local | Upload a local image to its registry. |
| `pull-docker-image` | local | Download an image with a fixed tag or digest from its registry. |
| `save-docker-image` | local | Write one or more local images to a tar archive (for transfer to a computer without internet). |
| `load-docker-image` | local | Read images from a tar archive into the local Docker image list. |
| `inspect-docker-image` | local | Show the main facts of a local image (id, digests, architecture, size, user, ports, entrypoint). |
| `get-image-digest` | local | Show the sha256 digest of an image, from the local copy or directly from the registry. |

### 18-kind - Kind (local clusters)

| Script | Kind | Purpose |
|---|---|---|
| `list-kind-clusters` | local | List the Kind clusters on this computer. |
| `get-kind-nodes` | local | List the node containers of a Kind cluster with image, status and published ports. |
| `get-kind-cluster-status` | local | Check that a Kind cluster exists, its node containers run and its API server answers. |
| `get-kind-kubeconfig` | local | Save the kubeconfig of a Kind cluster to a private file (it contains an administrator key). |
| `load-image-into-kind` | local | Copy a local Docker image straight into the nodes of a Kind cluster (no registry needed). |
| `load-image-archive-into-kind` | local | Load images from a tar archive into the nodes of a Kind cluster. |
| `create-local-registry` | local | Start a local container registry on localhost:5001 (or show that it already runs). |
| `connect-kind-registry` | change | Teach the nodes of a Kind cluster that localhost:5001 means the local registry container. |
| `check-kind-registry` | local | Check that the local registry runs, is reachable from this computer and is wired into the Kind nodes. |
| `check-kind-network` | local | Inspect the Docker network of Kind and explain which address means what. |
| `check-kind-port-mappings` | local | Show which ports of a Kind cluster are published on this computer and what to do when none are. |

### 19-azure-aks - Azure AKS

| Script | Kind | Purpose |
|---|---|---|
| `check-azure-login` | local | Check whether the Azure CLI is signed in and which subscription is active. |
| `azure-login` | local | Sign in to Azure with the Azure CLI (browser or device code). |
| `azure-logout` | local | Sign out of the Azure CLI on this computer. |
| `get-azure-account` | local | Show the signed-in Azure account and the active subscription. |
| `list-azure-subscriptions` | local | List the Azure subscriptions your account can use and which one is active. |
| `set-azure-subscription` | local | Make another subscription the active one for the Azure CLI on this computer. |
| `list-azure-resource-groups` | local | List the resource groups of the subscription. |
| `list-aks-clusters` | local | List the AKS clusters of the subscription or of one resource group. |
| `get-aks-cluster-info` | local | Show the main facts of an AKS cluster (version, region, tier, address, node resource group). |
| `get-aks-cluster-status` | read | Check that an AKS cluster is running, provisioned successfully and reachable with kubectl. |
| `get-aks-cluster-version` | local | Show the Kubernetes version of the control plane and of every node pool. |
| `get-aks-upgrade-versions` | local | List the Kubernetes versions an AKS cluster can be upgraded to. |
| `get-aks-credentials` | change | Add the access details of an AKS cluster to your kubeconfig (or write them to a separate file). |
| `convert-aks-kubeconfig` | change | Convert AKS kubeconfig entries to sign in through kubelogin with your Azure CLI session. |
| `check-aks-connectivity` | read | Check every step between this computer and an AKS cluster (Azure sign-in, cluster state, kubeconfig, API server, permissions). |
| `check-aks-private-cluster` | local | Show whether an AKS cluster is private and check that its API address resolves and is reachable from here. |
| `get-aks-node-pools` | local | List the node pools of an AKS cluster with size, count, autoscaling and version. |
| `get-aks-node-pool-status` | read | Show the state of one node pool in Azure and of its nodes in Kubernetes. |
| `get-aks-node-pool-capacity` | local | Show how many nodes and pods each node pool can hold and how the cluster autoscaler is set. |
| `get-aks-network-profile` | local | Show the network settings of an AKS cluster (plugin, policy engine, address ranges, outbound type). |
| `get-aks-loadbalancers` | read | List the Azure load balancers of an AKS cluster and the Kubernetes Services that use them. |
| `get-aks-public-ips` | local | List the public IP addresses in the node resource group of an AKS cluster. |
| `get-aks-managed-identity` | local | Show the managed identities of an AKS cluster (control plane and kubelet). |
| `get-aks-oidc-issuer` | local | Show whether the OIDC issuer of an AKS cluster is enabled and its address. |
| `check-aks-workload-identity` | read | Check whether Azure workload identity is enabled and which ServiceAccounts use it. |
| `check-aks-azure-rbac` | local | Show how an AKS cluster signs users in and authorizes them (Entra ID, Azure RBAC, Kubernetes RBAC, local accounts). |
| `get-aks-addons` | local | List the add-ons and managed features that are enabled on an AKS cluster. |
| `get-aks-monitoring-status` | read | Show whether managed Prometheus, Container insights and managed Grafana are connected to an AKS cluster. |
| `get-aks-istio-status` | read | Show whether AKS manages Istio on a cluster (the service mesh add-on) and how it is set up. |
| `get-aks-keda-status` | read | Show whether AKS manages KEDA on a cluster (the KEDA add-on). |
| `get-aks-storage-classes` | read | List the storage classes of an AKS cluster and explain the built-in Azure ones. |
| `check-aks-disk-csi` | read | Check that the Azure Disk CSI driver is enabled and running. |
| `check-aks-file-csi` | read | Check that the Azure Files CSI driver is enabled and running. |
| `get-aks-diagnostics` | local | Show the last Azure operation on an AKS cluster and where its diagnostic logs are sent. |
| `get-aks-activity-logs` | local | List recent Azure activity-log entries for an AKS cluster (who changed what and whether it worked). |
| `list-acr-registries` | local | List the Azure Container Registries of the subscription. |
| `get-acr-info` | local | Show the main settings of one Azure Container Registry. |
| `login-acr` | local | Sign Docker in to an Azure Container Registry with your Azure CLI identity. |
| `check-acr-access` | local | Check that an Azure Container Registry exists, is healthy and that you can read from it. |
| `check-aks-acr-integration` | local | Check that an AKS cluster can pull images from an Azure Container Registry. |
| `build-acr-image` | change | Build a container image inside Azure Container Registry (no local Docker needed) and store it there. |
| `push-acr-image` | local | Push a locally built image to an Azure Container Registry (signs Docker in first). |
| `list-acr-repositories` | local | List the image repositories of an Azure Container Registry. |
| `list-acr-tags` | local | List the tags of one image repository in an Azure Container Registry, newest first. |
| `get-azure-keyvault-info` | local | Show the main settings of an Azure Key Vault (never its secrets). |
| `check-keyvault-integration` | read | Check whether an AKS cluster can use Azure Key Vault through the Secrets Store CSI driver. |
| `generate-aks-report` | read | Produce one report about an AKS cluster (Azure settings, add-ons, identity, network and the view from kubectl). |

### 20-istio - Istio (installation and management)

| Script | Kind | Purpose |
|---|---|---|
| `check-istio-prerequisites` | read | Check that this cluster and this computer are ready for a self-managed Istio installation. |
| `get-istio-version` | read | Show the Istio version of the control plane, the gateways and this computer's istioctl. |
| `detect-istio-installation` | read | Find out whether Istio is installed, by whom (Helm or the AKS add-on) and in which mode. |
| `add-istio-repository` | local | Add the official Istio Helm chart repository to this computer (or refresh it). |
| `get-istio-chart-versions` | local | List the chart versions that the Istio repository offers, newest first. |
| `install-istio-base` | change | Stage 1 of the Istio installation: install the base chart (CRDs and cluster-wide resources). |
| `verify-istio-base` | read | Verify stage 1 - the Istio base release is deployed and every Istio CRD is established. |
| `install-istiod` | change | Stage 2 of the Istio installation: install the control plane (istiod). |
| `verify-istiod` | read | Verify stage 2 - istiod is running, its Service has endpoints and its admission webhooks exist. |
| `install-istio-gateway` | change | Stage 3 of the Istio installation: install the ingress gateway (the front door of the mesh). |
| `verify-istio-gateway` | read | Verify stage 3 - the ingress gateway pods are ready and the Service has an address. |
| `get-ingress-gateway-status` | read | Show the ingress gateway pods, Service address, ports and the Gateway resources bound to it. |
| `get-ingress-gateway-logs` | read | Show the access and error log of the ingress gateway (every request that came in through the front door). |
| `port-forward-ingress-gateway` | local | Forward local ports to the ingress gateway so that the demo host names work on a computer without a load balancer. |
| `get-istio-status` | read | Show a one-page health summary of the mesh - control plane, gateways, CRDs, injection and proxies. |
| `get-istio-components` | read | List the Istio workloads (control plane, gateways, CNI, ztunnel) with readiness and image. |
| `get-istio-crds` | read | List the Istio CustomResourceDefinitions with API group, served versions and age. |
| `get-istio-revisions` | read | List the installed Istio control plane revisions and the tags that point to them. |
| `get-istio-proxies` | read | List the pods that have an Istio sidecar proxy, with the proxy image and pod state. |
| `get-istio-proxy-status` | read | Show whether every proxy has received the latest configuration from istiod (SYNCED or STALE). |
| `get-istio-proxy-config` | read | Show the complete configuration of one pod's sidecar proxy (listeners, routes, clusters, endpoints, secrets) in one view. |
| `get-istio-errors` | read | Collect the signs of trouble in the mesh - unready components, warning events and known errors in the istiod log. |
| `analyze-istio` | read | Run Istio's configuration analyzer to find mistakes in routing and security resources. |
| `check-sidecar-injection` | read | Check whether a namespace is set up for sidecar injection and whether its pods really have sidecars. |
| `enable-sidecar-injection` | change | Label a namespace so that new pods in it get an Istio sidecar. |
| `disable-sidecar-injection` | change | Remove the injection labels from a namespace so that new pods get no sidecar. |
| `restart-injected-deployment` | change | Restart the Deployments of a namespace (or one of them) so that their pods are created again with a sidecar. |
| `verify-sidecars` | read | Verify that every running pod of a namespace has a ready sidecar proxy. |
| `uninstall-istio-gateway` | destroy | Remove the ingress gateway release (the Gateway resources and routes are kept). |
| `uninstall-istiod` | destroy | Remove the Istio control plane release (running sidecars keep their last configuration). |
| `uninstall-istio-base` | destroy | Remove the Istio base release. The CRDs (and with them all Istio resources) are kept unless --delete-crds is given. |
| `get-istio-listeners` | read | Show the listeners (the ports the proxy accepts traffic on) of one pod's sidecar proxy. |
| `get-istio-routes` | read | Show the HTTP routes (which host and path goes to which cluster) of one pod's sidecar proxy. |
| `get-istio-clusters` | read | Show the clusters (the destinations the proxy knows, with their TLS settings) of one pod's sidecar proxy. |
| `get-istio-endpoints` | read | Show the endpoints (the pod addresses behind each destination, with health) of one pod's sidecar proxy. |
| `get-istio-certificates` | read | Show the certificates (the workload identity the proxy presents for mutual TLS) of one pod's sidecar proxy. |
| `upgrade-istio-base` | change | Upgrade the Istio base chart (CRDs) release to the pinned (or given) chart version. |
| `upgrade-istiod` | change | Upgrade the Istio control plane release to the pinned (or given) chart version. |
| `upgrade-istio-gateway` | change | Upgrade the Istio ingress gateway release to the pinned (or given) chart version. |

### 21-istio-routing - Istio gateway and traffic management

| Script | Kind | Purpose |
|---|---|---|
| `install-gateway-config` | change | Install the shared Gateway (hosts, HTTPS with the TLS Secret, HTTP to HTTPS redirect) with the toolkit's Helm chart. |
| `uninstall-gateway-config` | destroy | Remove the shared Gateway release (the gateway pods and the TLS Secret are kept). |
| `install-istio-routing` | change | Install the routes of the demonstration applications (one VirtualService per host) with the toolkit's Helm chart. |
| `uninstall-istio-routing` | destroy | Remove the route release of the demonstration applications. |
| `create-istio-gateway` | change | Create or update an Istio Gateway - the listener configuration of the ingress gateway for a set of hosts. |
| `get-istio-gateways` | read | List Istio Gateways with pod selector, listeners, hosts and TLS Secret. |
| `describe-istio-gateway` | read | Show one Istio Gateway in full - every listener, host and TLS setting. |
| `delete-istio-gateway` | destroy | Delete an Istio Gateway (the gateway pods keep running but stop serving its hosts). |
| `get-virtual-services` | read | List VirtualServices with hosts, gateways, destinations (with weights) and timeouts. |
| `describe-virtual-service` | read | Show one VirtualService in full - matches, rewrites, destinations, weights, timeouts and retries. |
| `delete-virtual-service` | destroy | Delete a VirtualService (requests for its hosts then get HTTP 404 at the gateway). |
| `create-destination-rule` | change | Create or update a DestinationRule - how to talk to a Service (TLS mode) and which versions (subsets) it has. |
| `get-destination-rules` | read | List DestinationRules with host, TLS mode, subsets and traffic policies. |
| `delete-destination-rule` | destroy | Delete a DestinationRule (routes that use its subsets then fail). |
| `create-service-entry` | change | Create or update a ServiceEntry so that the mesh knows a destination outside the cluster. |
| `get-service-entries` | read | List ServiceEntries with hosts, ports, location and resolution. |
| `create-traffic-split` | change | Create or update a route that divides traffic for a host between two Services by weight. |
| `configure-request-timeout` | change | Set the request timeout of a route (how long the proxy waits for the backend before answering 504). |
| `configure-retries` | change | Set the retry policy of a route (how often and when the proxy tries a failed request again). |
| `check-gateway-listeners` | read | Check that the ingress gateway can serve its Gateways - pods ready, ports exposed, TLS Secrets present. |
| `check-gateway-routes` | read | Check that every VirtualService points to a gateway that exists and that serves the route's hosts. |
| `check-gateway-backends` | read | Check that every route destination is a Service that exists and has ready endpoints. |
| `check-route-conflicts` | read | Find competing routing configuration - hosts claimed by several VirtualServices, or served by both routing APIs. |
| `test-gateway-route` | read | Send one HTTPS request through the ingress gateway for a host and path, and report the answer. |
| `configure-demo-hosts` | read | Show the hosts-file lines that make the demonstration host names point to the ingress gateway (nothing is changed). |
| `create-gateway-api-route` | change | Optional Kubernetes Gateway API: create or update an HTTPRoute that sends a host (and path) to a Service. |
| `create-virtual-service` | change | Create or update a VirtualService: send requests for a host (and optionally a path) to a Service. |
| `create-host-route` | change | Create or update a host-based route: everything for one host name goes to one Service. |
| `create-path-route` | change | Create or update a path-based route: one path prefix of a shared host goes to a Service. |
| `create-https-route` | change | Create or update a public HTTPS route: a host on the shared gateway, TLS ending at the gateway. |
| `create-http-route` | change | Create or update an in-mesh HTTP route: requests between workloads for a Service host (no gateway). |
| `create-canary-route` | change | Create or update a canary release: a small share of requests goes to the new version of a Service. |
| `create-blue-green-route` | change | Create or update a blue-green switch: all requests go to ONE of two complete versions of a Service. |
| `configure-connection-pool` | change | Set connection limits for calls to a Service (in the DestinationRule of that Service). |
| `configure-outlier-detection` | change | Set outlier detection: stop sending requests to pods that keep failing (in the DestinationRule of that Service). |
| `configure-circuit-breaker` | change | Set a circuit breaker: small connection limits plus removal of failing pods (in the DestinationRule of that Service). |

### 22-istio-security - Istio JWT validation and authorization policies

| Script | Kind | Purpose |
|---|---|---|
| `install-istio-security` | change | Install the demonstration's security policies with the toolkit's Helm chart, one stage at a time. |
| `uninstall-istio-security` | destroy | Remove the demonstration's security policy release (workloads then accept every caller again). |
| `allow-keycloak-jwks` | change | Let istiod download Keycloak's token-signing keys by accepting plain HTTP on Keycloak's port 8080 (a documented exception to STRICT mutual TLS). |
| `create-request-authentication` | change | Create or update a RequestAuthentication - tell a workload's sidecar how to check bearer tokens (issuer, keys, audience). |
| `get-request-authentication` | read | List RequestAuthentications with workload selector, issuer, audiences and key address. |
| `delete-request-authentication` | destroy | Delete a RequestAuthentication (the workload then no longer checks tokens). |
| `create-authorization-policy` | change | Create or update an AuthorizationPolicy from its parts - who (workload or token identity), what (method, path, port) and which token claims. |
| `get-authorization-policies` | read | List AuthorizationPolicies with action, workload selector and a summary of their rules. |
| `describe-authorization-policy` | read | Show one AuthorizationPolicy in full. |
| `delete-authorization-policy` | destroy | Delete an AuthorizationPolicy. |
| `create-default-deny-policy` | change | Last stage: refuse every request in the namespace that no ALLOW policy permits. |
| `check-authorization-policies` | read | Check a namespace's authorization set-up for the usual mistakes (rules that can never match, missing token validation, no default deny). |
| `test-authorization-policy` | read | Send one request from a test pod to a Service and compare the HTTP status with what the policies should produce. |
| `test-jwt-authentication` | read | Test token checking on a Service with three requests - no token, a forged token and (optionally) a real token. |
| `generate-authorization-report` | read | Write a report of every authentication and authorization object of a namespace (for reviews and audits). |
| `allow-service-account` | change | Create or update an ALLOW policy for calls from named service accounts (workload identities). |
| `allow-namespace` | change | Create or update an ALLOW policy for calls from whole namespaces. |
| `allow-jwt-principal` | change | Create or update an ALLOW policy for requests that carry a valid token (optionally of one user, optionally only for some paths). |
| `allow-jwt-role` | change | Create or update an ALLOW policy for requests whose token carries one of the given roles. |
| `allow-http-method` | change | Create or update an ALLOW policy for requests with the given HTTP methods (from any caller). |
| `allow-http-path` | change | Create or update an ALLOW policy for requests for the given paths (from any caller). |
| `deny-http-path` | change | Create or update a DENY policy that refuses the given paths for everyone (for example administrative endpoints). |

### 23-mtls - Mutual TLS (Istio-managed and Java-managed)

| Script | Kind | Purpose |
|---|---|---|
| `get-mtls-status` | read | Show the mutual TLS situation of a namespace - the mode in force, exceptions, sidecar coverage and client-side TLS settings. |
| `get-peer-authentication` | read | List PeerAuthentication policies with workload selector, mode and port-level exceptions. |
| `get-destination-rule-tls` | read | List the client-side TLS settings of DestinationRules (how callers are told to connect to a host). |
| `get-workload-identity` | read | List the pods of a namespace with their service account and the mesh identity (SPIFFE ID) that follows from it. |
| `get-spiffe-identity` | read | Read the mesh identity (SPIFFE ID) of one pod from the certificate its sidecar actually holds. |
| `get-proxy-certificates` | read | List the certificates of one pod's sidecar with identity, validity and days left. |
| `get-certificate-expiration` | read | List the TLS Secrets of a namespace with the expiry date and days left of their certificates. |
| `create-demo-ca` | change | Create a private certificate authority (CA) for the demonstration - one key and one self-signed CA certificate. |
| `create-kubernetes-tls-secret` | change | Create or update a Kubernetes TLS Secret from certificate and key files (optionally with the CA certificate as ca.crt). |
| `validate-certificate-chain` | read | Check that a certificate was issued by a given CA and is inside its validity period. |
| `verify-certificate-san` | read | Check that a certificate is valid for the given names (subject alternative names). |
| `verify-certificate-expiration` | read | Check that a certificate does not expire within a given number of days. |
| `enable-namespace-mtls` | change | Set the mutual TLS mode of a namespace with a PeerAuthentication (STRICT, PERMISSIVE or DISABLE). |
| `enable-workload-mtls` | change | Set the mutual TLS mode of one workload, optionally with a different mode for single ports. |
| `configure-istio-mutual-tls` | change | Tell callers to always use mesh mutual TLS for a host with a DestinationRule (tls.mode ISTIO_MUTUAL). |
| `configure-java-mtls` | change | Store the Java mTLS demonstration certificates as Kubernetes Secrets for java-mtls-server and java-mtls-client. |
| `test-mtls-success` | read | Positive test: a caller INSIDE the mesh reaches a Service (the connection that must work). |
| `test-mtls-rejection` | read | Negative test: a plain-text caller OUTSIDE the mesh must be refused by a STRICT workload. |
| `verify-mtls` | read | Verify mutual TLS in a namespace with evidence from configuration, controlled tests and (when available) telemetry. |
| `generate-mtls-report` | read | Write a mutual TLS report for a namespace - policies, identities and client-side TLS settings (for reviews and audits). |
| `enable-mtls-permissive` | change | Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual TLS and plain text). |
| `enable-mtls-strict` | change | Set the mutual TLS mode of a namespace to STRICT (accept ONLY mutual TLS). |
| `create-server-certificate` | change | Create a private key and a server certificate (with the DNS names and IP addresses clients will use), signed by the demonstration CA. |
| `create-client-certificate` | change | Create a private key and a client certificate (the identity a client presents to a server that asks for one), signed by the demonstration CA. |
| `create-java-keystore` | change | Create a PKCS12 key store: a private key with its certificate chain, for a Java application's OWN identity. |
| `create-java-truststore` | change | Create a PKCS12 trust store: the CA certificates a Java application TRUSTS. |
| `test-invalid-certificate` | read | Negative test for Java mTLS: connect to a server with a client certificate from an UNTRUSTED certificate authority and expect to be refused. |
| `test-expired-certificate` | read | Negative test for Java mTLS: connect to a server with an EXPIRED client certificate from the trusted certificate authority and expect to be refused. |

### 24-keycloak - Keycloak (installation and operation)

| Script | Kind | Purpose |
|---|---|---|
| `check-keycloak-prerequisites` | read | Check that everything Keycloak needs is in place before installing it (Secrets, database, namespace, gateway). |
| `create-keycloak-admin-secret` | change | Create the Secret with Keycloak's first administrator (user name and a generated or given password). |
| `install-keycloak` | change | Install Keycloak with the toolkit's Helm chart (or upgrade it when it is already installed). |
| `upgrade-keycloak` | change | Upgrade Keycloak to the pinned (or given) chart and image version, keeping the settings in use. |
| `get-keycloak-status` | read | Show a one-page status of Keycloak - workload, pods, version, addresses and health. |
| `get-keycloak-version` | read | Show the Keycloak version - the image of the workload and what the running server reports. |
| `get-keycloak-pods` | read | List the Keycloak pods with phase, readiness, restarts, node and age. |
| `get-keycloak-service` | read | List the Keycloak Services with type, ports and the pod addresses behind them. |
| `get-keycloak-errors` | read | Collect signs of trouble in Keycloak - unready pods, restarts, warning events and known error patterns in the log. |
| `check-keycloak-admin-access` | read | Check that the administration helper inside the Keycloak pod can sign in with the administrator Secret. |
| `check-keycloak-database` | read | Check Keycloak's database connection - Secret, address, reachability from the pod and Keycloak's own health check. |
| `check-keycloak-hostname` | read | Check that Keycloak's configured hostname matches the profile and that it is an https address. |
| `check-keycloak-issuer` | read | Check that a realm's issuer is the public https address, also when Keycloak is asked from inside the cluster. |
| `check-keycloak-discovery` | read | Check that a realm's OpenID Connect discovery document is served and complete. |
| `check-keycloak-jwks` | read | Check that a realm publishes its token-signing keys and that workloads inside the cluster can download them. |
| `check-keycloak-https` | read | Check the public HTTPS address of Keycloak from this computer - certificate trust, host name and an answer from the realm. |
| `port-forward-keycloak` | local | Forward a local port to Keycloak's HTTP port for a quick look without the gateway (not for signing in). |
| `restart-keycloak` | change | Restart the Keycloak pods one after another (a rolling restart). |
| `scale-keycloak` | change | Change the number of Keycloak pods. |
| `backup-keycloak` | read | Back up Keycloak - a dump of its database and an export of the realm configuration (without secrets). |
| `restore-keycloak` | destroy | Restore Keycloak's database from a dump made by backup-keycloak, then restart Keycloak. |
| `uninstall-keycloak` | destroy | Remove the Keycloak release. The database, its data and the Secrets are kept. |
| `get-keycloak-metrics` | read | Show Keycloak's Prometheus metrics, asked inside the pod (optionally only lines that match a pattern). |
| `get-keycloak-health` | read | Show Keycloak's readiness health check (including the database connection), asked inside the pod. |
| `get-keycloak-readiness` | read | Show whether Keycloak has finished starting (the startup health check), asked inside the pod. |

### 25-keycloak-realms - Keycloak realms, roles and groups

| Script | Kind | Purpose |
|---|---|---|
| `install-keycloak-realm` | change | Install the demonstration realm (roles, groups, clients, users, mappers) with the toolkit's Helm chart. |
| `upgrade-keycloak-realm` | change | Run the realm configuration again after changing its values (adds what is missing, updates managed clients). |
| `uninstall-keycloak-realm` | destroy | Remove the realm configuration release. The realm itself, its users and clients stay in Keycloak. |
| `validate-keycloak-realm` | read | Verify that the demonstration realm is complete - roles, groups, clients, users - and free of unsafe settings. |
| `list-keycloak-realms` | read | List the realms of this Keycloak with their state and display name. |
| `create-keycloak-realm` | change | Create an empty realm. |
| `describe-keycloak-realm` | read | Show the main settings of a realm - sign-in options, token and session lifetimes, security defences. |
| `update-keycloak-realm` | change | Change settings of a realm, given as NAME=VALUE pairs. |
| `export-keycloak-realm` | read | Export a realm's configuration to files - settings, clients (without secrets), roles and groups. |
| `import-keycloak-realm` | change | Import clients, roles, groups and users from a JSON file into an existing realm (partial import). |
| `delete-keycloak-realm` | destroy | Delete a realm with everything in it - users, clients, roles, groups and sessions. |
| `list-keycloak-roles` | read | List the realm roles. |
| `create-keycloak-role` | change | Create a realm role. |
| `list-keycloak-groups` | read | List the groups of a realm. |
| `create-keycloak-group` | change | Create a group in a realm. |
| `assign-keycloak-group-role` | change | Give realm roles to a group (every member then has them). |
| `enable-keycloak-events` | change | Switch on the storage of sign-in events (and optionally administration events) for a realm. |
| `get-keycloak-events` | read | List the latest stored sign-in events of a realm (logins, failed logins, token errors). |

### 26-keycloak-clients - Keycloak clients, scopes and mappers

| Script | Kind | Purpose |
|---|---|---|
| `create-keycloak-client-secret` | change | Generate a client secret and store it as a Kubernetes Secret in the Keycloak namespace and in the application's namespace. |
| `sync-keycloak-client-secret` | change | Tell Keycloak the client secret that is stored in the Kubernetes Secret (repair a mismatch without creating a new value). |
| `rotate-keycloak-client-secret` | change | Replace a client's secret with a new random value - in the Kubernetes Secrets and in Keycloak together. |
| `list-keycloak-clients` | read | List the clients of a realm with the sign-in flows they may use. |
| `describe-keycloak-client` | read | Show one client in detail - flows, redirect URIs, web origins and mappers (never the secret). |
| `create-keycloak-client` | change | Create a client of one of four safe types - web (code flow with PKCE), service (client credentials), api (resource server) or public (browser app with PKCE). |
| `update-keycloak-client` | change | Change simple settings of a client, given as NAME=VALUE pairs. |
| `configure-keycloak-redirect-uri` | change | Replace the redirect URIs (and optionally web origins and root URL) of a client. |
| `create-keycloak-client-scope` | change | Create a client scope - a named bundle of claims that clients can request. |
| `create-keycloak-protocol-mapper` | change | Add a protocol mapper to a client - a rule that writes a claim into its tokens (audience, realm roles or groups). |
| `configure-keycloak-audience` | change | Make a client's tokens name an API as their audience (adds an audience mapper). |

### 27-keycloak-users - Keycloak users, passwords and sessions

| Script | Kind | Purpose |
|---|---|---|
| `create-keycloak-demo-users-secret` | change | Generate a random password for each demonstration user and store them in a Kubernetes Secret. |
| `export-demo-user-credentials` | read | Write the demonstration users' passwords from the Kubernetes Secret into a private local file, so that you can sign in. |
| `list-keycloak-users` | read | List the users of a realm. |
| `get-keycloak-user` | read | Show one user - account state, groups and roles. |
| `create-keycloak-user` | change | Create a user, set the password, and optionally add groups and roles. |
| `reset-keycloak-password` | change | Set a new password for a user (from a protected file, a Kubernetes Secret or a hidden prompt). |
| `assign-keycloak-user-role` | change | Give realm roles directly to a user. |
| `assign-keycloak-user-group` | change | Add a user to groups. |
| `get-keycloak-sessions` | read | List the active sign-in sessions of a user. |
| `logout-keycloak-user` | change | End every session of a user (single sign-out by an administrator). |
| `disable-keycloak-user` | change | Block a user's account: no sign-in, no new tokens (the account and its data are kept). |
| `enable-keycloak-user` | change | Unblock a user's account so that the user can sign in again. |

### 28-postgresql - PostgreSQL (database for Keycloak)

| Script | Kind | Purpose |
|---|---|---|
| `create-postgresql-secret` | change | Generate the database passwords and store them as Kubernetes Secrets - for PostgreSQL and (the same application password) for Keycloak. |
| `rotate-postgresql-password` | change | Give the application database user a new random password - in both Kubernetes Secrets and in PostgreSQL itself. |
| `install-postgresql` | change | Install PostgreSQL with the toolkit's Helm chart (or upgrade it when it is already installed). |
| `upgrade-postgresql` | change | Upgrade the PostgreSQL release to the pinned chart version, keeping the settings in use. |
| `get-postgresql-status` | read | Show a one-page status of PostgreSQL - workload, pod, storage, version and whether it accepts connections. |
| `get-postgresql-pods` | read | List the PostgreSQL pods with phase, readiness, restarts, node and age. |
| `get-postgresql-service` | read | Show the PostgreSQL Service - address, port and the pod behind it. |
| `get-postgresql-logs` | read | Show the PostgreSQL server log, with the usual filters and with credentials masked. |
| `get-postgresql-errors` | read | Collect signs of trouble in PostgreSQL - unready pod, restarts, storage problems and error lines in the log. |
| `check-postgresql-readiness` | read | Check that PostgreSQL is up and answers SQL, and that the Keycloak database and user exist. |
| `check-postgresql-connectivity` | read | Check from another namespace that the PostgreSQL Service resolves and its port accepts connections. |
| `list-postgresql-databases` | read | List the databases with owner and size. |
| `create-postgresql-database` | change | Create a database owned by an existing user. |
| `create-postgresql-user` | change | Create a database user that can log in, with a password from a file, a Kubernetes Secret or a hidden prompt. |
| `grant-postgresql-permissions` | change | Give a user full rights on one database (connect, create objects in the public schema). |
| `get-postgresql-connections` | read | List the open client connections and compare their number with the server's limit. |
| `get-postgresql-storage` | read | Show the storage of PostgreSQL - volume claims, their size and state, and how large each database is. |
| `backup-postgresql` | read | Back up one database into a local file with pg_dump. |
| `restore-postgresql` | destroy | Restore one database from a backup file made by backup-postgresql (existing content is replaced). |
| `port-forward-postgresql` | local | Forward a local port to PostgreSQL for a database tool on this computer (debugging only). |
| `uninstall-postgresql` | destroy | Remove the PostgreSQL release. The data volume is kept unless --delete-data is given. |

### 29-java-build - Java Build

| Script | Kind | Purpose |
|---|---|---|
| `check-java-version` | local | Check that this computer has the Java version (a JDK 25) the demonstration applications are built with. |
| `check-maven-version` | local | Check the Maven Wrapper of every application and, if Maven is installed, its version. |
| `clean-java-project` | local | Delete the build output (the target folder) of one application. |
| `compile-java-project` | local | Compile the source code of one application (no tests, no jar). |
| `test-java-project` | local | Run the automated tests (JUnit) of one application. |
| `package-java-project` | local | Build the runnable jar of one application (target/NAME.jar). |
| `build-java-application` | local | Build one application - test and package it, and with --tag also build its container image. |
| `build-all-java-applications` | local | Build all seven demonstration applications, one after the other. |
| `run-java-application` | local | Start one application on this computer from its built jar (stop it with Ctrl+C). |
| `get-java-dependencies` | local | List the libraries one application uses (the Maven dependency tree). |
| `build-java-docker-image` | local | Build the container image of one application (multi-stage Dockerfile, non-root runtime user). |
| `push-java-docker-image` | local | Push the container image of one application to its registry. |
| `load-java-image-kind` | local | Copy the container image of one application into the nodes of a Kind cluster (no registry needed). |

### 30-java-deploy - Java Deployment

| Script | Kind | Purpose |
|---|---|---|
| `upgrade-java-application` | change | Change the image tag (or the number of pods) of a deployed application and keep all its other settings. |
| `restart-java-application` | change | Restart the pods of one application one after the other (for example after a Secret changed). |
| `rollback-java-application` | change | Return one application to an earlier Helm revision (by default the previous one). |
| `delete-java-application` | destroy | Remove one application from the cluster (its Helm release with Deployment, Service and ServiceAccount). |
| `get-java-application-status` | read | Show whether one application is deployed and healthy - release, image, pods, restarts and recent problems. |
| `get-java-application-logs` | read | Show the logs of one application (all its pods), with passwords and tokens masked. |
| `get-java-application-errors` | read | Show only the error lines and stack traces in the logs of one application. |
| `check-java-health` | read | Ask one application whether it is alive and ready (Spring Boot health endpoints on the management port). |
| `check-java-readiness` | read | Check that every pod of one application is Ready and that its Service has endpoints. |
| `test-java-api` | read | Test java-api-server from inside the cluster - public greeting, refusal without a token and (optionally) calls with a real token. |
| `test-java-mtls` | read | Run the mutual TLS demonstrations of java-mtls-client against java-mtls-server - one call that must work and three that must be refused. |
| `deploy-java-home` | change | Deploy java-home (the public landing page) with the toolkit's Helm chart, or upgrade it to another image tag. |
| `deploy-java-web-client` | change | Deploy java-web-client (the web application with Keycloak sign-in) with the toolkit's Helm chart, or upgrade it to another image tag. |
| `deploy-java-api-server` | change | Deploy java-api-server (the grocery store API) with the toolkit's Helm chart, or upgrade it to another image tag. |
| `deploy-java-service-client` | change | Deploy java-service-client (the program that signs in with client credentials) with the toolkit's Helm chart, or upgrade it to another image tag. |
| `deploy-java-admin` | change | Deploy java-admin (the administrator-only web application) with the toolkit's Helm chart, or upgrade it to another image tag. |
| `deploy-java-mtls-server` | change | Deploy java-mtls-server (the HTTPS server that requires a client certificate) with the toolkit's Helm chart, or upgrade it to another image tag. |
| `deploy-java-mtls-client` | change | Deploy java-mtls-client (the HTTPS client that presents a client certificate) with the toolkit's Helm chart, or upgrade it to another image tag. |

### 31-sso - Single Sign-On

| Script | Kind | Purpose |
|---|---|---|
| `configure-sso` | change | Prepare single sign-on for the demonstration applications (Option A) - client secrets, user passwords, realm, and a check. |
| `configure-oidc-client` | change | Make one sign-in client ready - its secret in Kubernetes and its redirect address in Keycloak. |
| `configure-oidc-resource-server` | change | Let the service mesh check access tokens for the API in addition to the application (an Istio RequestAuthentication). |
| `create-oauth2-proxy-secret` | change | Create the Secret OAuth2 Proxy needs - client id, client secret and a random cookie secret (Option B). |
| `install-oauth2-proxy` | change | Install OAuth2 Proxy, the sign-in helper for the gateway (Option B), wired to the Keycloak realm. |
| `get-oauth2-proxy-status` | read | Show whether OAuth2 Proxy is installed and ready, and whether the mesh knows it as an external authorizer. |
| `configure-external-authorization` | change | Register OAuth2 Proxy as an external authorizer in Istio's mesh configuration (Option B, step 2). |
| `configure-gateway-authentication` | change | Protect one host at the gateway - every browser request must be signed in through OAuth2 Proxy (Option B, step 3). |
| `check-oidc-discovery` | read | Check the addresses and settings Keycloak publishes for a realm (the OpenID Connect discovery document). |
| `check-oidc-issuer` | read | Compare the issuer in three places - Keycloak, the applications and the mesh. They must be identical, character by character. |
| `check-oidc-audience` | read | Check that tokens for the API carry its name as audience, and that the API asks for it. |
| `check-oidc-redirect` | read | Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one. |
| `check-jwks` | read | Check that Keycloak publishes its signing keys and that the applications and the mesh fetch them from an address they can reach. |
| `get-access-token` | read | Fetch a token from Keycloak into a private file - for a program (client credentials) or for a demonstration user (browser-style sign-in). |
| `decode-jwt` | local | Show what is written in a token (issuer, user, roles, audience, expiry) without printing the token itself. |
| `test-client-credentials` | read | Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call. |
| `test-service-account-access` | read | Test what a program may and may not do - the service account reads products, but neither stock nor administration data. |
| `test-oidc-login` | read | Sign one demonstration user in like a browser does and check the tokens Keycloak returns. |
| `test-sso-login` | read | Test the whole sign-in journey - public page, redirect to Keycloak, sign-in, and a call to the API with the user's token. |
| `test-sso-logout` | read | Test that a logout really ends the Keycloak session - afterwards the refresh token is refused. |
| `test-session-expiration` | read | Show every clock of a sign-in (session and token lifetimes) and check that they are sensible and that old tokens are refused. |
| `test-api-authentication` | read | Test that the API tells callers apart - no token, a forged token, an outdated token and a real token. |
| `test-api-authorization` | read | Test that the API gives one user exactly the rights of the user's roles - reading, stock, and administration data. |
| `test-role-access` | read | Test the whole role table - sign in as admin, developer, user1 and viewer and compare what each may read with the design. |
| `test-public-home` | read | Test that the public home page and its assets need no sign-in, and that nothing else is served there. |
| `test-protected-page` | read | Test that a protected page is not shown without sign-in - the visitor is redirected to the sign-in instead. |
| `generate-sso-report` | read | Write one report about single sign-on - Keycloak addresses, issuer, keys, redirects, client credentials and the role table. |

### 32-keda - KEDA (event-driven autoscaling)

| Script | Kind | Purpose |
|---|---|---|
| `check-keda-prerequisites` | read | Check that this cluster and this computer are ready for a self-managed KEDA installation. |
| `detect-keda-installation` | read | Find out whether KEDA is installed, by whom (Helm or the AKS add-on) and which parts run. |
| `add-keda-repository` | local | Add the official KEDA Helm chart repository to this computer (or refresh it). |
| `install-keda` | change | Install KEDA with its official Helm chart (operator, metrics API server, admission webhooks). |
| `upgrade-keda` | change | Upgrade KEDA to the pinned (or given) chart version. |
| `uninstall-keda` | destroy | Remove KEDA. ScaledObjects stop working and their HPAs disappear; workloads keep their current replica count. |
| `get-keda-version` | read | Show the KEDA version - the images that run and the pinned version of this toolkit. |
| `get-keda-status` | read | Show a one-page health summary of KEDA - its three components, the external metrics API and the scaling rules. |
| `get-keda-crds` | read | List the KEDA CustomResourceDefinitions with served versions and age. |
| `get-keda-errors` | read | Collect signs of trouble in KEDA - unready components, failing ScaledObjects, warning events and error lines in the operator log. |
| `get-scaled-objects` | read | List ScaledObjects with target, limits, trigger types and their state (ready, active, fallback, paused). |
| `describe-scaled-object` | read | Show one ScaledObject in full - specification, conditions and the HPA KEDA made for it. |
| `create-scaled-object` | change | Create or update a ScaledObject for a Deployment with one trigger - cpu, memory, cron, prometheus, rabbitmq, kafka or azure-servicebus. |
| `update-scaled-object` | change | Change the limits and timing of a ScaledObject (replica limits, polling interval, cooldown). |
| `delete-scaled-object` | destroy | Delete a ScaledObject. KEDA removes its HPA; the workload keeps the replica count it has at that moment. |
| `get-scaled-jobs` | read | List ScaledJobs with their trigger types and limits. |
| `create-scaled-job` | change | Create or update a ScaledJob that starts one job per waiting RabbitMQ message. |
| `delete-scaled-job` | destroy | Delete a ScaledJob (jobs that already run are allowed to finish). |
| `get-trigger-authentication` | read | List TriggerAuthentications with the Secrets or identity they use (never the values). |
| `create-trigger-authentication` | change | Create or update a TriggerAuthentication - where a trigger finds its credentials (a Secret or a workload identity). |
| `get-keda-metrics` | read | Show what the autoscaler of one ScaledObject currently measures - metric, current value and target. |
| `check-keda-scaler` | read | Check one ScaledObject end to end - target, triggers, the HPA KEDA made, competing autoscalers and recent events. |
| `watch-keda-scaling` | read | Watch the autoscalers that KEDA made - current and desired replicas - refreshing until Ctrl+C or the time limit. |
| `install-keda-scaling` | change | Install the demonstration's scaling rules (ScaledObjects for the Java applications) with the toolkit's Helm chart. |
| `uninstall-keda-scaling` | destroy | Remove the demonstration's scaling rules (the workloads keep their current replica count). |
| `get-keda-operator-status` | read | Show the state of the KEDA operator (it reads the triggers and creates the HPAs). |
| `get-keda-metrics-server` | read | Show the state of KEDA's metrics API server (it serves trigger values to the HPAs). |
| `get-keda-webhook-status` | read | Show the state of KEDA's admission webhooks (they refuse invalid or conflicting ScaledObjects). |
| `pause-scaled-object` | change | Pause a ScaledObject: KEDA stops scaling and (optionally) holds a fixed number of replicas. |
| `resume-scaled-object` | change | Resume a paused ScaledObject: KEDA scales again from the triggers. |

### 33-autoscaling - Autoscaling and load tests

| Script | Kind | Purpose |
|---|---|---|
| `install-metrics-server` | change | Install Metrics Server, the source of CPU and memory numbers for 'kubectl top' and for CPU or memory based autoscaling. |
| `check-metrics-api` | read | Check the metrics APIs that autoscalers read - resource metrics (CPU, memory), custom metrics and external metrics. |
| `get-resource-metrics` | read | Show the current CPU and memory use of the pods in a namespace (optionally per container). |
| `get-hpa` | read | List HorizontalPodAutoscalers with target, current and desired replicas, limits and who made them. |
| `describe-hpa` | read | Show one HorizontalPodAutoscaler in detail - metrics with current and target values, conditions and events. |
| `create-hpa` | change | Create or update a HorizontalPodAutoscaler that scales a Deployment on CPU and/or memory use. |
| `update-hpa` | change | Change the replica limits of a HorizontalPodAutoscaler. |
| `delete-hpa` | destroy | Delete a HorizontalPodAutoscaler (the workload keeps the replica count it has at that moment). |
| `watch-hpa` | read | Refresh the list of HorizontalPodAutoscalers every few seconds until Ctrl+C or the time limit. |
| `watch-replica-count` | read | Refresh the replica counts of the Deployments in a namespace until Ctrl+C or the time limit. |
| `get-autoscaling-events` | read | List the events about scaling - decisions of HPAs and KEDA, and replica changes of Deployments. |
| `check-scaling-target` | read | Check that a Deployment is fit to be autoscaled - requests set, healthy, and ruled by exactly one autoscaler. |
| `generate-http-traffic` | change | Send a bounded, rate-limited stream of HTTP requests to a demonstration Service from a test pod, in the foreground. |
| `start-load-test` | change | Start a bounded, rate-limited load test as a Kubernetes Job that ends by itself. |
| `stop-load-test` | change | Stop a running load test at once - delete the load test Job and tell a foreground traffic generator to end. |
| `generate-queue-messages` | change | Publish a number of demonstration messages to a RabbitMQ queue, to give a queue-driven autoscaler something to react to. |
| `deploy-queue-worker` | change | Deploy the demonstration worker - a tiny Deployment that takes messages from a RabbitMQ queue one by one, so a queue-driven autoscaler has something to scale. |
| `consume-queue-messages` | change | Take demonstration messages out of a RabbitMQ queue (and show what is left), to let a queue-driven autoscaler scale back. |
| `verify-scale-to-zero` | read | Verify that a workload reaches zero replicas once its triggers are quiet. |
| `generate-scaling-report` | read | Write a report of the autoscaling set-up and recent scaling activity of a namespace. |
| `verify-scale-up` | read | Verify that a Deployment scaled UP to at least a given number of ready replicas. |
| `verify-scale-down` | read | Verify that a Deployment scaled DOWN to at most a given number of ready replicas. |

### 34-prometheus - Prometheus monitoring

| Script | Kind | Purpose |
|---|---|---|
| `install-prometheus` | change | Install the Prometheus monitoring stack (Prometheus Operator, Prometheus, Alertmanager, kube-state-metrics, node exporter and Grafana) with the kube-prometheus-stack chart. |
| `uninstall-prometheus` | destroy | Remove the Prometheus monitoring stack (its stored metrics are lost; the CRDs and your monitors stay). |
| `install-monitoring-config` | change | Install the toolkit's monitoring rules - scrape configuration for Istio, Java, KEDA and Keycloak, alert rules and Grafana dashboards. |
| `uninstall-monitoring-config` | destroy | Remove the toolkit's monitoring rules (scrape configuration, alert rules and dashboards). |
| `get-prometheus-status` | read | Show a one-page health summary of Prometheus - pods, readiness, scrape targets and firing alerts. |
| `get-prometheus-pods` | read | List the pods of the monitoring stack with readiness, restarts and node. |
| `get-prometheus-targets` | read | List what Prometheus scrapes - every target with its health and last error. |
| `check-prometheus-targets` | read | Check that Prometheus has targets, that none is down, and that the monitors the toolkit expects are present. |
| `get-prometheus-rules` | read | List the alerting and recording rules that Prometheus has loaded, with state and health. |
| `get-prometheus-alerts` | read | List the alerts that are pending or firing right now. |
| `get-prometheus-metrics` | read | List the names of the metrics Prometheus knows, optionally only those that match a pattern. |
| `query-prometheus` | read | Run a PromQL query and show the current result - one row per series. |
| `query-prometheus-range` | read | Run a PromQL query over a period and show the values over time. |
| `export-prometheus-results` | read | Run a PromQL query (current value or a period) and save the result to a file. |
| `check-prometheus-scraping` | read | Check whether the pods of a namespace are scraped by Prometheus, and why not if they are missing. |
| `check-java-metrics` | read | Check that the metrics of the Java (Spring Boot) applications in a namespace arrive in Prometheus. |
| `check-keda-metrics` | read | Check that KEDA's own metrics arrive in Prometheus and show scaler activity and errors. |
| `check-istio-metrics` | read | Check that Istio's traffic and control plane metrics arrive in Prometheus, and show mTLS share and error rate. |
| `create-service-monitor` | change | Create or update a ServiceMonitor - tell Prometheus to scrape the pods behind a Service. |
| `check-service-monitors` | read | Check the ServiceMonitors of a namespace - does each one select a Service, and does that Service have the named port? |
| `port-forward-prometheus` | local | Forward a local port to the Prometheus user interface (for your eyes only). |
| `get-service-monitors` | read | List ServiceMonitors - the rules that tell Prometheus which Services to scrape. |
| `get-pod-monitors` | read | List PodMonitors - the rules that tell Prometheus which pods to scrape. |

### 35-grafana - Grafana dashboards

| Script | Kind | Purpose |
|---|---|---|
| `create-grafana-admin-secret` | change | Create the Secret with Grafana's administrator (user name and a generated or given password). |
| `install-grafana` | change | Install a standalone Grafana (only for clusters that do not already have the one from the monitoring stack). |
| `uninstall-grafana` | destroy | Remove the standalone Grafana (dashboards and data sources kept in ConfigMaps stay). |
| `get-grafana-status` | read | Show the state of Grafana - pods, Service, administrator secret, data sources and dashboards. |
| `configure-grafana-datasource` | change | Add or update a Grafana data source (Prometheus, Jaeger, Loki or Tempo) through a labelled ConfigMap. |
| `get-grafana-datasources` | read | List the ConfigMaps that provide Grafana data sources. |
| `import-grafana-dashboard` | change | Load a dashboard (a JSON file exported from Grafana) into Grafana through a labelled ConfigMap. |
| `list-grafana-dashboards` | read | List the dashboards that are provided to Grafana through ConfigMaps, with their folder. |
| `port-forward-grafana` | local | Forward a local port to Grafana (for your eyes only) and say how to sign in. |

### 36-kiali - Kiali (service mesh console)

| Script | Kind | Purpose |
|---|---|---|
| `install-kiali` | change | Install the Kiali server with its official Helm chart (read-only, token sign-in, not exposed). |
| `uninstall-kiali` | destroy | Remove the Kiali server (nothing in the mesh depends on it). |
| `get-kiali-status` | read | Show the state of Kiali - pods, Service, sign-in method and the services it reads from. |
| `configure-kiali` | change | Point Kiali at Prometheus, Grafana and Jaeger (re-applies the Helm release with the new addresses). |
| `get-kiali-login-token` | change | Create a short-lived Kubernetes token for signing in to Kiali and save it to a private file (it is not shown). |
| `port-forward-kiali` | local | Forward a local port to the Kiali console (for your eyes only). |

### 37-tracing - Distributed tracing (Jaeger and OpenTelemetry)

| Script | Kind | Purpose |
|---|---|---|
| `install-jaeger` | change | Install Jaeger (version 2, all-in-one, traces kept in memory) for the tracing demonstration. |
| `uninstall-jaeger` | destroy | Remove Jaeger (all stored traces are lost). |
| `get-jaeger-status` | read | Show the state of Jaeger - pods, Service ports and whether the mesh is configured to send traces to it. |
| `port-forward-jaeger` | local | Forward a local port to the Jaeger user interface (for your eyes only). |
| `install-opentelemetry` | change | Install the OpenTelemetry Operator, which can add the OpenTelemetry Java agent to pods without changing their image. |
| `uninstall-opentelemetry` | destroy | Remove the OpenTelemetry Operator (pods keep an already injected agent until they restart). |
| `get-opentelemetry-status` | read | Show the state of the OpenTelemetry Operator and list the Instrumentation objects and the workloads that use them. |
| `enable-istio-tracing` | change | Tell the Istio sidecars (of one namespace, or the whole mesh) to record traces and send them to the tracing backend. |
| `disable-istio-tracing` | change | Stop the Istio sidecars (of one namespace, or the whole mesh) from recording traces - removes the Telemetry object that enable-istio-tracing made. |
| `configure-java-tracing` | change | Switch tracing on (or off) for a Java Deployment by letting the OpenTelemetry Operator inject the Java agent. |
| `check-distributed-tracing` | read | Check the whole tracing chain - backend, mesh configuration, application agents - and show which services have delivered traces. |

### 38-certificates - Certificates and cert-manager

| Script | Kind | Purpose |
|---|---|---|
| `install-cert-manager` | change | Install cert-manager with its official Helm chart (including its CRDs). |
| `uninstall-cert-manager` | destroy | Remove cert-manager. Issued certificates keep working until they expire, but nothing renews them any more. |
| `get-cert-manager-status` | read | Show the state of cert-manager - its three components, CRDs, issuers and certificates that are not ready. |
| `get-certificates` | read | List cert-manager Certificates with readiness, Secret, issuer, expiry and planned renewal. |
| `describe-certificate` | read | Show one Certificate in detail - specification, conditions, events and its recent requests. |
| `get-certificate-requests` | read | List CertificateRequests - one per attempt to issue or renew a certificate - with approval and result. |
| `create-self-signed-issuer` | change | Create a self-signed issuer - certificates that sign themselves, for bootstrapping a CA or quick tests. |
| `create-ca-issuer` | change | Create a CA issuer - cert-manager signs certificates with a CA whose certificate and key are in a Secret. |
| `create-certificate` | change | Ask cert-manager for a certificate - creates a Certificate object; the result lands in a TLS Secret and is renewed automatically. |
| `create-gateway-certificate` | change | Ask cert-manager for the Istio gateway's certificate - a Certificate in the gateway's namespace whose Secret the Gateway resource names as credentialName. |
| `create-gateway-tls-secret` | change | Create or update the Istio gateway's TLS Secret from certificate and key files you already have (no cert-manager needed). |
| `check-certificate-chain` | read | Check the certificate in a TLS Secret - readable, chain complete up to its CA, valid for a host name, and not about to expire. |
| `check-keycloak-certificate` | read | Check that the gateway's certificate covers Keycloak's public host name and is valid. |
| `check-certificate-expiration` | read | Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates. |
| `validate-tls-endpoint` | read | Connect to a TLS address, look at the certificate it presents and check name, expiry and trust. |
| `get-issuers` | read | List Issuers - certificate authorities that work in ONE namespace - with type and readiness. |
| `get-cluster-issuers` | read | List ClusterIssuers - certificate authorities that every namespace can use - with type and readiness. |
| `renew-certificate` | change | Ask cert-manager to issue a Certificate again now, without waiting for its renewal time. |
| `rotate-certificate` | change | Replace a Certificate AND its private key now - sets the key rotation policy to Always, then asks cert-manager to issue again. |

### 39-backup - Backup

| Script | Kind | Purpose |
|---|---|---|
| `backup-namespace` | read | Back up the configuration of a whole namespace - workloads, Services, ConfigMaps, RBAC, Istio, KEDA, monitoring and certificate objects. |
| `backup-application` | read | Back up everything that belongs to one application - every object that carries its name label. |
| `backup-persistent-data` | change | Take volume snapshots of PersistentVolumeClaims - only when the cluster's storage supports snapshots; otherwise explain what to do instead. |
| `backup-helm-release` | read | Save what is needed to reinstall a Helm release - chart name and version, and the values it was installed with. |
| `backup-keycloak-realm` | read | Export a Keycloak realm's configuration (settings, clients without secrets, roles, groups) into the backup folder. |
| `backup-keycloak-database` | read | Dump Keycloak's PostgreSQL database into a local file - the complete, restorable state of Keycloak. |
| `validate-backup` | read | Check a backup folder - all files present and unchanged (checksums), readable, and what it contains. |
| `backup-deployment` | read | Back up one Deployment as a portable manifest. |
| `backup-service` | read | Back up one Service as a portable manifest. |
| `backup-configmaps` | read | Back up the ConfigMaps of a namespace. |
| `backup-istio-configuration` | read | Back up the Istio configuration of a namespace (gateways, routes, destination rules, security policies, telemetry). |
| `backup-keda-configuration` | read | Back up the KEDA configuration of a namespace (ScaledObjects, ScaledJobs, TriggerAuthentications). |
| `backup-secrets` | read | Record which Secrets a namespace has (names and key names) - and, only on request, their values in encrypted form. |
| `backup-rbac` | read | Back up the access rules of a namespace - ServiceAccounts, Roles and RoleBindings (and labelled ClusterRoles on request). |

### 40-restore - Restore

| Script | Kind | Purpose |
|---|---|---|
| `restore-namespace` | change | Restore everything in a backup folder into a namespace, in a safe order, after checking for conflicts. |
| `restore-application` | change | Restore one application from a backup made by backup-application. |
| `restore-secrets` | change | Restore the Secrets of a backup from its encrypted file (asks for the passphrase without showing it). |
| `restore-helm-release` | change | Reinstall a Helm release from a backup - the saved chart version and values, with a chart you name. |
| `restore-keycloak-realm` | change | Bring realm objects (clients, roles, groups, optionally users) from an export file back into an existing realm. |
| `restore-keycloak-database` | destroy | Replace Keycloak's database with a dump made by backup-keycloak-database, then restart Keycloak. |
| `verify-restore` | read | Compare a namespace with a backup after a restore - is every object there, and are the workloads ready? |
| `restore-deployment` | change | Restore only the Deployments of a backup. |
| `restore-service` | change | Restore only the Services of a backup. |
| `restore-configmaps` | change | Restore only the ConfigMaps of a backup. |
| `restore-rbac` | change | Restore only the access rules of a backup (ServiceAccounts, Roles, RoleBindings, saved ClusterRoles). |
| `restore-istio-configuration` | change | Restore only the Istio configuration of a backup (gateways, routes, destination rules, security policies). |
| `restore-keda-configuration` | change | Restore only the KEDA configuration of a backup (ScaledObjects, ScaledJobs, TriggerAuthentications). |

### 41-security - Security Checks

| Script | Kind | Purpose |
|---|---|---|
| `get-privileged-pods` | read | List containers that run in privileged mode (full access to the node). |
| `get-root-containers` | read | List containers that are allowed to run as the root user. |
| `get-host-network-pods` | read | List pods that share the node's network, process or IPC namespace. |
| `get-host-path-volumes` | read | List pods that mount a folder of the node's own file system (hostPath). |
| `get-unrestricted-capabilities` | read | List containers that add Linux capabilities, keep the default set, or allow privilege escalation. |
| `get-pods-without-limits` | read | List containers that lack CPU or memory requests or a memory limit. |
| `get-pods-without-probes` | read | List containers that have no readiness probe or no liveness probe. |
| `check-pod-security-standards` | read | Compare the pods of a namespace with the Kubernetes Pod Security Standards (baseline and restricted). |
| `check-namespace-security` | read | Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets). |
| `check-network-isolation` | read | Review how well a namespace is isolated on the network (NetworkPolicies, Istio mTLS and authorization, exposed Services). |
| `check-public-services` | read | List everything that is reachable from outside the cluster (load balancers, node ports, Ingress and gateway hosts). |
| `generate-security-report` | read | Produce one security report for the whole cluster (risky workloads, RBAC, exposure, isolation). |

### 42-testing - Testing and Script Catalog

| Script | Kind | Purpose |
|---|---|---|
| `run-unit-tests` | local | Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster. |
| `run-helm-tests` | local | Check every Helm chart of the toolkit - lint, rendering with default and example values, unit tests, schema validation - without a cluster. |
| `run-java-tests` | local | Run the tests of the Java applications - JUnit, Spring Security, mock JWT, role and certificate tests - with the Maven Wrapper. |
| `run-cross-platform-tests` | local | Check that every script prints complete help without a cluster and that the Bash and PowerShell versions agree. |
| `run-integration-tests` | read | Test an installed demonstration from the outside in - cluster, DNS, workloads, routing configuration, the applications - reading only. |
| `run-security-tests` | read | Test the security of an installed demonstration - namespace hardening, policies, token checks at the mesh and at the API. |
| `run-sso-tests` | read | Test sign-in from end to end - discovery, issuer, keys, public page, protected page, login, single sign-on, logout, session end, API tokens, service accounts. |
| `run-mtls-tests` | read | Test mutual TLS - in the mesh (sidecars) and in the Java applications (their own certificates). |
| `run-keda-tests` | read | Test event-driven autoscaling - KEDA is installed, its metrics API answers, the scaler of a Deployment is ready and nothing competes with it. |
| `run-image-upgrade-tests` | change | Test the image upgrade from end to end on a TEST cluster - upgrade a service with two lanes, go back in the middle, upgrade completely and return to the first version. |
| `run-all-tests` | read | Run the test suites in order - always the ones without a cluster, and with --with-cluster also the ones for an installed demonstration. |
| `generate-test-report` | local | Print the recorded test results - one line per suite, or with --details one line per test. |
| `list-scripts` | local | List the scripts of the toolkit with their purpose - all of them or one category. |
| `search-scripts` | local | Find scripts by words in their name or purpose. |
| `get-script-help` | local | Show the help of any script without knowing its folder. |
| `generate-script-index` | local | Regenerate the scripts and the catalog (SCRIPT-INDEX.md, .html, .json, .csv) from the registry. |
| `validate-script-index` | local | Check the catalog - every script exists as .sh, .ps1 and .bat, nothing is missing from the catalog, and the files match the registry. |
| `validate-script-help` | local | Check that every script prints complete help - all sections present - without a cluster, credentials or other tools. |
| `validate-script-parity` | local | Check that the Bash and the PowerShell version of every script print exactly the same help. |

### 43-troubleshooting - Troubleshooting

| Script | Kind | Purpose |
|---|---|---|
| `diagnose-cluster` | read | Diagnose the cluster as a whole - API server, nodes, system pods, DNS, scheduling and recent warnings. |
| `diagnose-node` | read | Diagnose one node - readiness, pressure conditions, scheduling state, taints and the pods on it. |
| `diagnose-namespace` | read | Diagnose a namespace - which workloads are unhealthy, and the first evidence why. |
| `diagnose-deployment` | read | Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar. |
| `diagnose-pod` | read | Diagnose one pod - scheduling, containers, exit codes, restarts, readiness and events. |
| `diagnose-service` | read | Diagnose one Service - selector, matching pods, ready endpoints, ports and policies in the way. |
| `diagnose-dns` | read | Diagnose name resolution in the cluster - CoreDNS, its Service, and a lookup from a test pod. |
| `diagnose-network` | read | Diagnose why one pod cannot reach a Service - name, endpoints, policies, mutual TLS - with a real request from a test pod. |
| `diagnose-ingress` | read | Diagnose Kubernetes Ingress objects of a namespace - class, backends, address and TLS Secrets. |
| `diagnose-loadbalancer` | read | Diagnose a Service of type LoadBalancer - external address, events and the pods behind it. |
| `diagnose-image-pull` | read | Diagnose images that cannot be downloaded - which image, the registry's answer, and the pull credentials. |
| `diagnose-crashloop` | read | Diagnose containers that crash again and again - exit code, reason, restarts and what to read next. |
| `diagnose-oom` | read | Diagnose containers that were killed for using too much memory - who, when, and the limits in force. |
| `diagnose-pending-pod` | read | Diagnose pods that stay Pending - the scheduler's reason, unbound volumes, quotas, and the nodes' room. |
| `diagnose-probe-failure` | read | Diagnose failing startup, readiness and liveness probes of a Deployment - configuration, events and port mismatches. |
| `diagnose-helm` | read | Diagnose a Helm release - status, last operation, and whether the objects it created are healthy. |
| `diagnose-istio` | read | Diagnose the service mesh - control plane, injection, gateways, and whether the proxies have current configuration. |
| `diagnose-sidecar` | read | Diagnose the Istio sidecar of one pod - injected or not and why, ready or not, in sync or not. |
| `diagnose-mtls` | read | Diagnose mutual TLS problems in a namespace - the mode in force, conflicting rules, and pods outside the mesh. |
| `diagnose-certificate` | read | Diagnose a TLS Secret - readable, valid for a host, not expiring, chain complete - and cert-manager's state for it. |
| `diagnose-keycloak` | read | Diagnose Keycloak - pods, database, Secrets, health endpoints and its public address. |
| `diagnose-oidc` | read | Diagnose the OpenID Connect set-up between Keycloak, the mesh and the applications - issuer, keys, policies and client secrets. |
| `diagnose-postgresql` | read | Diagnose PostgreSQL - pod, volume, Secret, readiness and restarts. |
| `diagnose-java-startup` | read | Diagnose a Java (Spring Boot) Deployment that does not start - crashes, memory, probes, missing configuration and Secrets. |
| `diagnose-keda` | read | Diagnose KEDA autoscaling in a namespace - KEDA's own health, failing triggers, fallbacks and competing autoscalers. |
| `diagnose-hpa` | read | Diagnose one HorizontalPodAutoscaler - can it read its metrics, may it scale, is it at a limit? |
| `diagnose-prometheus` | read | Diagnose monitoring - is Prometheus up, does it scrape, and what is it missing? |
| `diagnose-jwt` | read | Diagnose a rejected access token - read its claims (without printing the token) and compare them with what the mesh accepts. |
| `diagnose-sso` | read | Diagnose single sign-on end to end - Keycloak, its public address and certificate, the mesh's token rules and the login proxy. |
| `diagnose-aks` | read | Diagnose an Azure AKS cluster from the Azure side - provisioning state, power state, node pools and available upgrades. |
| `collect-support-bundle` | read | Collect the reports that someone helping you will ask for - cluster, namespace, errors, events - into one folder, with secrets masked. |
| `diagnose-storage` | read | Diagnose storage problems of a namespace - claims, storage classes, provisioning events and pods that wait for volumes. |
| `diagnose-pvc` | read | Diagnose PersistentVolumeClaims of a namespace that stay unbound or cannot be mounted - claims, storage classes, provisioning events and pods that wait for volumes. |
| `diagnose-istio-gateway` | read | Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets. |
| `diagnose-ingress-gateway` | read | Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets. |
| `diagnose-401` | read | Diagnose an HTTP 401 (Unauthorized) answer - the caller did not prove who it is. |
| `diagnose-403` | read | Diagnose an HTTP 403 (Forbidden) answer - the caller is known but not allowed. |
| `diagnose-404` | read | Diagnose an HTTP 404 (Not Found) answer. |
| `diagnose-502` | read | Diagnose an HTTP 502 (Bad Gateway) answer - the proxy reached the backend but got garbage or a broken connection. |
| `diagnose-503` | read | Diagnose an HTTP 503 (Service Unavailable) answer - no healthy backend could be reached. |
| `diagnose-504` | read | Diagnose an HTTP 504 (Gateway Timeout) answer - the backend did not answer in time. |

### 44-reporting - Reports

| Script | Kind | Purpose |
|---|---|---|
| `generate-cluster-health-report` | read | Write a health report of the whole cluster - nodes, system components, workloads and warnings. |
| `generate-namespace-report` | read | Write a report of one namespace - workloads, Services, storage, autoscaling, configuration objects and current problems. |
| `generate-deployment-report` | read | Write a report of one Deployment - specification summary, rollout, pods, Service, autoscaler and events. |
| `generate-pod-report` | read | Write a report of one pod - containers, images, state, restarts, resources, conditions and events. |
| `generate-network-report` | read | Write a report of a namespace's network set-up - Services, endpoints, policies, mesh routes and gateways. |
| `generate-storage-report` | read | Write a report of a namespace's storage - claims, volumes, classes and which pods use them. |
| `generate-istio-report` | read | Write a report of the service mesh - control plane, gateways, injected namespaces, routes and security policies. |
| `generate-keycloak-report` | read | Write a report of Keycloak - installation, database, public address, realm objects and client secrets (names only). |
| `generate-keda-report` | read | Write a report of KEDA - installation, every ScaledObject with its triggers and state, and current problems. |
| `generate-troubleshooting-report` | read | Write a troubleshooting report of a namespace - every current problem with its evidence, in one document. |
| `generate-full-platform-report` | read | Write the complete set of reports as HTML pages with an index - cluster, namespace, network, storage, security, Istio, mutual TLS, Keycloak and KEDA. |

### 45-cleanup - Cleanup

| Script | Kind | Purpose |
|---|---|---|
| `get-deployment-inventory` | read | Show what this toolkit has installed in the current cluster, and for which demonstration. |
| `cleanup-test-pods` | destroy | Delete the test pods that the toolkit's network, mesh and token tests created. |
| `cleanup-load-tests` | destroy | Delete every load test Job that start-load-test created in a namespace. |
| `cleanup-demo-hosts` | read | Show the hosts-file lines of the demonstration, so that you can remove them yourself (nothing is changed). |
| `cleanup-demo` | destroy | Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests. |

### 46-demos - Demonstrations

| Script | Kind | Purpose |
|---|---|---|
| `run-basic-demo` | change | Run the smallest demonstration - check the cluster, create the namespace and deploy the public home page. |
| `run-istio-demo` | change | Install the service mesh with a gateway and an HTTPS route to the home page (or reuse an existing Istio). |
| `run-keycloak-demo` | change | Install PostgreSQL and Keycloak and configure the demonstration realm with its roles, groups, clients and users (or reuse what is there). |
| `run-sso-demo` | change | Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it). |
| `run-mtls-demo` | change | Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves. |
| `run-keda-demo` | change | Install KEDA (or reuse it) and set up two autoscaling demonstrations - an event-driven one with a RabbitMQ queue that scales from zero, and one for java-api-server. |
| `run-monitoring-demo` | change | Install Prometheus and Grafana with the demonstration dashboards and alerts (or reuse an existing Prometheus). |
| `run-complete-demo` | change | Run the complete demonstration in 36 steps - cluster checks, PostgreSQL, Istio, Keycloak, the Java applications, security, and optionally mutual TLS, KEDA and monitoring. |
| `verify-complete-demo` | read | Check the complete demonstration again without changing anything - applications, sign-in, roles, mesh security and scaling. |
| `cleanup-complete-demo` | destroy | Remove what the complete demonstration installed - by default only in the demonstration namespace. |

### 47-airgap - Air-Gapped Installation

| Script | Kind | Purpose |
|---|---|---|
| `get-version-matrix` | local | Show the pinned version of every component the toolkit installs or uses. |
| `list-required-charts` | local | List the Helm charts (name, version, repository) that an installation needs. |
| `list-required-images` | local | List the container images an installation needs - the pinned ones and, with --chart-dir, the images inside downloaded charts. |
| `list-required-tools` | local | List the command-line tools and versions that must be available inside the restricted network. |
| `download-required-tools` | local | Show where to download each command-line tool and how to verify it (the toolkit does not download programs for you). |
| `download-required-charts` | local | Download every pinned Helm chart as an archive into a folder (run where the internet is reachable). |
| `download-required-images` | local | Pull every pinned container image to this computer's Docker (run where the internet is reachable). |
| `export-image-archives` | local | Save every pinned container image as a .tar file for transport into the restricted network. |
| `import-image-archives` | local | Load image archives (.tar files) into this computer's Docker - the first step inside the restricted network. |
| `mirror-container-images` | local | Copy every pinned container image into the internal registry (pull, tag, push). |
| `mirror-helm-charts` | local | Push downloaded chart archives to an internal OCI registry. |
| `rewrite-image-references` | local | Write the settings that make the toolkit use mirrored images - a table from public name to internal name and a profile snippet. |
| `generate-offline-bundle` | local | Build a complete offline bundle - charts, image archives, the version list and checksums (run where the internet is reachable). |
| `validate-offline-bundle` | local | Check an offline bundle after transport - every file against its checksum, and that all pinned charts are there. |
| `check-internal-registry` | local | Check that an internal registry is configured, that the toolkit's own test images point at it, and - optionally - that this computer can pull from it. |
| `check-internal-repositories` | local | Check that charts and Java libraries come from internal sources - settings, files on disk and reachability. |
| `install-offline-components` | local | Check that everything is ready for an offline installation, then show the installation commands in order (the normal install scripts do the work). |

### 48-optional-components - Optional components

| Script | Kind | Purpose |
|---|---|---|
| `get-optional-components` | read | Show which optional components this toolkit knows and which of them are installed in the cluster. |
| `install-gateway-api-crds` | change | Install the Kubernetes Gateway API CRDs (the standard channel) in the version that matches the pinned Istio. |
| `install-rabbitmq` | change | Install a small RabbitMQ (one pod, management plugin, no persistent storage) for the event-driven autoscaling demonstration. |
| `uninstall-rabbitmq` | destroy | Remove the demonstration RabbitMQ and its Secrets (all queued messages are lost). |
| `install-redis` | change | Install a small Redis (one pod, password required, no persistence) for demonstrations. |
| `uninstall-redis` | destroy | Remove the demonstration Redis and its Secret (all cached data is lost). |
| `install-kafka` | change | Create a single-node Kafka cluster with the Strimzi operator (the official Strimzi example, sized for a demonstration). |
| `get-kafka-status` | read | Show the state of the Kafka clusters that Strimzi manages - readiness, version, listeners and pods. |
| `uninstall-kafka` | destroy | Delete the demonstration Kafka cluster (its volume claim, and with it the data, is kept unless you delete it). |
| `get-rabbitmq-status` | read | Show the state of the demonstration RabbitMQ - pod, image, Service and restarts. |
| `get-redis-status` | read | Show the state of the demonstration Redis - pod, image, Service and restarts. |
| `install-external-secrets` | change | Install the External Secrets Operator with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-external-secrets` | change | Upgrade the External Secrets Operator to the pinned (or given) chart version. |
| `uninstall-external-secrets` | destroy | Remove the External Secrets Operator (its Helm release). CRDs and persistent volumes are kept. |
| `get-external-secrets-status` | read | Show the state of the External Secrets Operator - Helm release, pods, images and Services. |
| `verify-external-secrets` | read | Verify that the External Secrets Operator is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-external-secrets-errors` | read | Collect signs of trouble in the External Secrets Operator - unready pods, blocked containers, restarts and warning events. |
| `install-keyvault-csi-provider` | change | Install the Azure Key Vault provider for the Secrets Store CSI driver with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-keyvault-csi-provider` | change | Upgrade the Azure Key Vault provider for the Secrets Store CSI driver to the pinned (or given) chart version. |
| `uninstall-keyvault-csi-provider` | destroy | Remove the Azure Key Vault provider for the Secrets Store CSI driver (its Helm release). CRDs and persistent volumes are kept. |
| `get-keyvault-csi-provider-status` | read | Show the state of the Azure Key Vault provider for the Secrets Store CSI driver - Helm release, pods, images and Services. |
| `verify-keyvault-csi-provider` | read | Verify that the Azure Key Vault provider for the Secrets Store CSI driver is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-keyvault-csi-provider-errors` | read | Collect signs of trouble in the Azure Key Vault provider for the Secrets Store CSI driver - unready pods, blocked containers, restarts and warning events. |
| `install-keda-http-addon` | change | Install the KEDA HTTP add-on with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-keda-http-addon` | change | Upgrade the KEDA HTTP add-on to the pinned (or given) chart version. |
| `uninstall-keda-http-addon` | destroy | Remove the KEDA HTTP add-on (its Helm release). CRDs and persistent volumes are kept. |
| `get-keda-http-addon-status` | read | Show the state of the KEDA HTTP add-on - Helm release, pods, images and Services. |
| `verify-keda-http-addon` | read | Verify that the KEDA HTTP add-on is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-keda-http-addon-errors` | read | Collect signs of trouble in the KEDA HTTP add-on - unready pods, blocked containers, restarts and warning events. |
| `install-strimzi` | change | Install the Strimzi operator for Apache Kafka with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-strimzi` | change | Upgrade the Strimzi operator for Apache Kafka to the pinned (or given) chart version. |
| `uninstall-strimzi` | destroy | Remove the Strimzi operator for Apache Kafka (its Helm release). CRDs and persistent volumes are kept. |
| `get-strimzi-status` | read | Show the state of the Strimzi operator for Apache Kafka - Helm release, pods, images and Services. |
| `verify-strimzi` | read | Verify that the Strimzi operator for Apache Kafka is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-strimzi-errors` | read | Collect signs of trouble in the Strimzi operator for Apache Kafka - unready pods, blocked containers, restarts and warning events. |
| `install-loki` | change | Install Grafana Loki (log storage) with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-loki` | change | Upgrade Grafana Loki (log storage) to the pinned (or given) chart version. |
| `uninstall-loki` | destroy | Remove Grafana Loki (log storage) (its Helm release). CRDs and persistent volumes are kept. |
| `get-loki-status` | read | Show the state of Grafana Loki (log storage) - Helm release, pods, images and Services. |
| `verify-loki` | read | Verify that Grafana Loki (log storage) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-loki-errors` | read | Collect signs of trouble in Grafana Loki (log storage) - unready pods, blocked containers, restarts and warning events. |
| `install-tempo` | change | Install Grafana Tempo (trace storage) with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-tempo` | change | Upgrade Grafana Tempo (trace storage) to the pinned (or given) chart version. |
| `uninstall-tempo` | destroy | Remove Grafana Tempo (trace storage) (its Helm release). CRDs and persistent volumes are kept. |
| `get-tempo-status` | read | Show the state of Grafana Tempo (trace storage) - Helm release, pods, images and Services. |
| `verify-tempo` | read | Verify that Grafana Tempo (trace storage) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-tempo-errors` | read | Collect signs of trouble in Grafana Tempo (trace storage) - unready pods, blocked containers, restarts and warning events. |
| `install-argocd` | change | Install Argo CD (GitOps deployment) with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-argocd` | change | Upgrade Argo CD (GitOps deployment) to the pinned (or given) chart version. |
| `uninstall-argocd` | destroy | Remove Argo CD (GitOps deployment) (its Helm release). CRDs and persistent volumes are kept. |
| `get-argocd-status` | read | Show the state of Argo CD (GitOps deployment) - Helm release, pods, images and Services. |
| `verify-argocd` | read | Verify that Argo CD (GitOps deployment) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-argocd-errors` | read | Collect signs of trouble in Argo CD (GitOps deployment) - unready pods, blocked containers, restarts and warning events. |
| `install-jenkins` | change | Install Jenkins (build server) with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-jenkins` | change | Upgrade Jenkins (build server) to the pinned (or given) chart version. |
| `uninstall-jenkins` | destroy | Remove Jenkins (build server) (its Helm release). CRDs and persistent volumes are kept. |
| `get-jenkins-status` | read | Show the state of Jenkins (build server) - Helm release, pods, images and Services. |
| `verify-jenkins` | read | Verify that Jenkins (build server) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-jenkins-errors` | read | Collect signs of trouble in Jenkins (build server) - unready pods, blocked containers, restarts and warning events. |
| `install-opensearch` | change | Install OpenSearch (search and log analytics) with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-opensearch` | change | Upgrade OpenSearch (search and log analytics) to the pinned (or given) chart version. |
| `uninstall-opensearch` | destroy | Remove OpenSearch (search and log analytics) (its Helm release). CRDs and persistent volumes are kept. |
| `get-opensearch-status` | read | Show the state of OpenSearch (search and log analytics) - Helm release, pods, images and Services. |
| `verify-opensearch` | read | Verify that OpenSearch (search and log analytics) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-opensearch-errors` | read | Collect signs of trouble in OpenSearch (search and log analytics) - unready pods, blocked containers, restarts and warning events. |
| `install-openldap` | change | Install OpenLDAP (directory server) with its official Helm chart, pinned in config/versions.yaml. |
| `upgrade-openldap` | change | Upgrade OpenLDAP (directory server) to the pinned (or given) chart version. |
| `uninstall-openldap` | destroy | Remove OpenLDAP (directory server) (its Helm release). CRDs and persistent volumes are kept. |
| `get-openldap-status` | read | Show the state of OpenLDAP (directory server) - Helm release, pods, images and Services. |
| `verify-openldap` | read | Verify that OpenLDAP (directory server) is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident. |
| `get-openldap-errors` | read | Collect signs of trouble in OpenLDAP (directory server) - unready pods, blocked containers, restarts and warning events. |

### 49-image-upgrades - Image List and Upgrades

| Script | Kind | Purpose |
|---|---|---|
| `list-images` | local | Show the global image list - every service with its current and previous version, and every image and chart version the platform is pinned to. |
| `get-running-images` | read | List every container image that pods run right now, per workload - in all namespaces, or in one. |
| `compare-images` | read | Compare the image list with the cluster - does every service run the version the list says? |
| `set-image-version` | local | Write a version into the image list without rolling anything out (for example after a deployment made in another way). |
| `check-image-upgrade-prerequisites` | read | Check that a service can be upgraded with two lanes - list entry, running Helm release, Istio, routes, test pod and room for high availability. |
| `start-image-upgrade` | change | Start the new version of a service next to the running one (step 1 of an upgrade) - it gets no requests yet. |
| `test-image-candidate` | read | Test the new version of a service before it gets any requests (step 2 of an upgrade) - pods, restarts, health endpoint and a smoke request. |
| `set-image-traffic` | change | Send a share of the requests for a service to its new version and the rest to the current one - on every Istio route to the service. |
| `shift-image-traffic` | change | Move the requests to the new version step by step (step 3 of an upgrade), watch its health after every step, and go back by itself when it is unhealthy. |
| `get-image-upgrade-status` | read | Show where an upgrade stands - the version of each lane, ready pods, the share of requests on every route and the health of the new version. |
| `promote-image-upgrade` | change | Make the new version the current one (step 4 of an upgrade) - all requests go to it, the main release is upgraded, the extra lane is removed and the image list is updated. |
| `rollback-image-upgrade` | change | Go back to the version before - in seconds while an upgrade is in progress, and by rolling out the previous version again after it was finished. |
| `upgrade-image` | change | Upgrade one service to a new image version in one command - new version next to the old one, tests, requests moved with Istio, made permanent - and back by itself when a check fails. |

## 11. Explanation of every command

### `list-scripts`

List the scripts of the toolkit with their purpose - all of them or one category.

The index at the back of a cookbook: every recipe with one line about what it makes, grouped by chapter.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/list-scripts.sh --category 24`

### `search-scripts`

Find scripts by words in their name or purpose.

Tests are like the opening checklist: try every till and every door before customers arrive. This script looks through the tests for the text you give it.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/search-scripts.sh --text "client secret"`

### `get-script-help`

Show the help of any script without knowing its folder.

Tests are like the opening checklist: try every till and every door before customers arrive. This script reads the current tests and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/get-script-help.sh --name install-keycloak --examples`

### `generate-script-index`

Regenerate the scripts and the catalog (SCRIPT-INDEX.md, .html, .json, .csv) from the registry.

The class list is printed from the school's register. When a pupil joins, you change the register and print the list again - you do not write on the printed list.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `python3 <root>/tools/generate.py --check`
  - `python3 <root>/tools/generate.py`
- **Another example:** `./scripts/42-testing/generate-script-index.sh`

### `validate-script-index`

Check the catalog - every script exists as .sh, .ps1 and .bat, nothing is missing from the catalog, and the files match the registry.

Tests are like the opening checklist: try every till and every door before customers arrive. This script checks the tests against the rules before anything is applied.

- **Kind of operation:** works on this computer only

### `validate-script-help`

Check that every script prints complete help - all sections present - without a cluster, credentials or other tools.

Tests are like the opening checklist: try every till and every door before customers arrive. This script checks the tests against the rules before anything is applied.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/validate-script-help.sh`

### `validate-script-parity`

Check that the Bash and the PowerShell version of every script print exactly the same help.

Tests are like the opening checklist: try every till and every door before customers arrive. This script checks the tests against the rules before anything is applied.

- **Kind of operation:** works on this computer only
- **Another example:** `./scripts/42-testing/validate-script-parity.sh`

## 12. Expected output

| Script | What you should see |
|---|---|
| `list-scripts` | The requested information on standard output. Progress and hints go to standard error. |
| `search-scripts` | The requested information on standard output. Progress and hints go to standard error. |
| `get-script-help` | The requested information on standard output. Progress and hints go to standard error. |
| `generate-script-index` | The requested information on standard output. Progress and hints go to standard error. |
| `validate-script-index` | The requested information on standard output. Progress and hints go to standard error. |
| `validate-script-help` | The requested information on standard output. Progress and hints go to standard error. |
| `validate-script-parity` | The requested information on standard output. Progress and hints go to standard error. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/42-testing/validate-script-index.sh` - Check the catalog - every script exists as .sh, .ps1 and .bat, nothing is missing from the catalog, and the files match the registry.
- `./scripts/42-testing/validate-script-help.sh --category 07-pods` - Check that every script prints complete help - all sections present - without a cluster, credentials or other tools.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Guessing a script name. | Search for a word: `search-scripts` with `--text certificate`. |
| Reading the script file to learn its options. | Use `--help`. It lists every option, examples for both platforms, the commands it runs and its exit codes. |
| Editing generated files. | Change the registry and regenerate; otherwise your change is lost. |
| Using a `delete` script to look around. | Scripts that only read start with get, check, describe, list, diagnose or verify. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| The catalog and the files do not match. | `validate-script-index` |
| Bash and PowerShell behave differently. | `validate-script-parity` |
| A help text is incomplete. | `validate-script-help` |
| You cannot find a script. | `search-scripts` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The catalog lists the risk level and the permissions of every script, so that you can decide before you run it.
- Read-only scripts never need more than read permissions.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

The catalog is part of the toolkit. There is nothing to clean up.

## 18. Official links

- <https://www.shellcheck.net/wiki/Home>
- <https://bats-core.readthedocs.io/en/stable/>
- <https://pester.dev/docs/quick-start>
- <https://helm.sh/docs/helm/helm_lint/>
- <https://playwright.dev/docs/intro>

---

Next: [Kubectl Command Reference](11-Kubectl-Command-Reference.md) - Back to the [list of guides](README.md).
