# Generic Kubernetes Guide

> Use the toolkit with any conforming cluster - on premises, another cloud, or a lab - by telling it what your cluster offers.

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

"Generic" means: no assumptions. The toolkit talks to the Kubernetes API and asks the cluster what it has - a load balancer, a default storage class, a metrics server - instead of guessing from the name of a product.

## 2. Why it matters

Clusters differ in the things around Kubernetes: how traffic gets in, where volumes come from, which registry is allowed. Knowing those four or five facts up front saves hours of confusion later.

## 3. How it works

The `generic` and `onprem` profiles start with safe choices: a ClusterIP gateway reached by port-forward, the default storage class, images from the registry you name. You then change single settings to match your cluster.

Managed control planes often hide etcd and the scheduler. The health scripts report such parts as "not accessible", not as failed.

## 4. Grocery store analogy

A cluster is like the whole grocery store: many departments working together under one roof.

## 5. School analogy

A cluster is like the whole school: many buildings and classrooms run as one place.

## 6. Architecture diagram

**Namespace organization**

```mermaid
flowchart TB
  subgraph C["Cluster"]
    subgraph SYS["kube-system (protected)"]
      DNS["CoreDNS"]
    end
    subgraph IS["istio-system"]
      ISTIOD["istiod"]
    end
    subgraph IG["istio-ingress"]
      GW["Ingress gateway"]
    end
    subgraph ID["identity"]
      KC["Keycloak"]
    end
    subgraph DB["database"]
      PG[("PostgreSQL")]
    end
    subgraph DEMO["demo"]
      APPS["Java applications"]
    end
    subgraph MON["monitoring"]
      PROM["Prometheus and Grafana"]
    end
    subgraph KEDA["keda"]
      KO["KEDA operator"]
    end
  end
  GW --> APPS
  APPS --> KC
  KC --> PG
  PROM -. "scrapes" .-> APPS
  KO -. "scales" .-> APPS
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- `kubectl` and `helm`.
- A kubeconfig for the cluster and the right to create namespaces - or namespaces prepared for you.
- A registry the cluster can pull from.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Create the profile: `initialize-config` with `--name generic` (or `onprem`).
2. Find out what the cluster offers: `get-cluster-info`, `get-cluster-storage-info`, `get-ingress-classes`, `check-metrics-server`.
3. Check your own rights: `check-cluster-permissions`.
4. Set REGISTRY_HOST and the host names in the profile.
5. Preview an installation: `run-complete-demo` with `--dry-run`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `CLUSTER_DNS_DOMAIN` | `cluster.local` | Internal DNS domain, almost always `cluster.local`. |
| `REGISTRY_HOST` | `(empty)` | Registry the cluster pulls from. |
| `IMAGE_PULL_POLICY` | `IfNotPresent` | When nodes download images. |
| `ISTIO_GATEWAY_NAMESPACE` | `istio-ingress` | Namespace of the ingress gateway. |
| `PROTECTED_NAMESPACES` | `default,kube-system,kube-public,kube-node-lease,istio-system,aks-istio-system,gatekeeper-system,calico-system,tigera-operator` | Namespaces the toolkit refuses to delete or clean. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Show the addresses of the control plane and core services | `./scripts/02-cluster/get-cluster-info.sh` | `scripts\02-cluster\get-cluster-info.bat` |
| Show the kubectl client version and the cluster (server) version | `./scripts/02-cluster/get-cluster-version.sh` | `scripts\02-cluster\get-cluster-version.bat` |
| List CPU, memory and pod capacity of every node, and what is left for workloads | `./scripts/02-cluster/get-cluster-capacity.sh` | `scripts\02-cluster\get-cluster-capacity.bat` |
| Show storage classes, CSI drivers and the state of persistent volumes | `./scripts/02-cluster/get-cluster-storage-info.sh` | `scripts\02-cluster\get-cluster-storage-info.bat` |
| Show what can be read about the cluster network (DNS, pod ranges, network plugin) | `./scripts/02-cluster/get-cluster-network-info.sh` | `scripts\02-cluster\get-cluster-network-info.bat` |
| List the system add-ons running in kube-system and say which platform components are present | `./scripts/02-cluster/get-cluster-addons.sh` | `scripts\02-cluster\get-cluster-addons.bat` |
| Check which cluster-wide reads your account may perform | `./scripts/02-cluster/check-cluster-permissions.sh` | `scripts\02-cluster\check-cluster-permissions.bat` |
| Check that the resource metrics API (Metrics Server) is installed and answering | `./scripts/02-cluster/check-metrics-server.sh` | `scripts\02-cluster\check-metrics-server.bat` |
| List IngressClasses and which one is the default | `./scripts/11-networking/get-ingress-classes.sh` | `scripts\11-networking\get-ingress-classes.bat` |
| List StorageClasses with provisioner, reclaim policy and which one is the default | `./scripts/12-storage/get-storage-classes.sh` | `scripts\12-storage\get-storage-classes.bat` |

## 11. Explanation of every command

### `get-cluster-info`

Show the addresses of the control plane and core services.

A cluster is like the whole grocery store: many departments working together under one roof. This script reads the current cluster parts and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl cluster-info`

### `get-cluster-version`

Show the kubectl client version and the cluster (server) version.

A cluster is like the whole grocery store: many departments working together under one roof. This script reads the current cluster parts and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **Another example:** `./scripts/02-cluster/get-cluster-version.sh --output json`

### `get-cluster-capacity`

List CPU, memory and pod capacity of every node, and what is left for workloads.

A node is like one work area of the store with its own counters and power outlets; employees (pods) are placed on it. This script reads the current nodes and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get nodes [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/02-cluster/get-cluster-capacity.sh --output json`

### `get-cluster-storage-info`

Show storage classes, CSI drivers and the state of persistent volumes.

Persistent storage is like the stock room: what is put there is still there tomorrow, even when the staff changes. This script reads the current volumes and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get storageclasses -o go-template=<fields>`
  - `kubectl get csidrivers -o go-template=<fields>`
  - `kubectl get persistentvolumes -o go-template=<fields>`
- **Another example:** `./scripts/02-cluster/get-cluster-storage-info.sh --output json`

### `get-cluster-network-info`

Show what can be read about the cluster network (DNS, pod ranges, network plugin).

Networking is like the aisles, doors and phone lines of the store: the paths people and messages travel. This script reads the current network paths and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get service kube-dns --namespace=kube-system -o jsonpath={.spec.clusterIP}`
  - `kubectl get service kubernetes --namespace=default -o jsonpath={.spec.clusterIP}`
  - `kubectl get nodes -o go-template=<fields>`
  - `kubectl get ingressclasses -o go-template=<fields>`
- **Another example:** `./scripts/02-cluster/get-cluster-network-info.sh --output json`

### `get-cluster-addons`

List the system add-ons running in kube-system and say which platform components are present.

A cluster is like the whole grocery store: many departments working together under one roof. This script reads the current cluster parts and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **Another example:** `./scripts/02-cluster/get-cluster-addons.sh --output json`

### `check-cluster-permissions`

Check which cluster-wide reads your account may perform.

RBAC is like the job descriptions of the store: a cashier may open the till, only the manager may open the safe. This script inspects the permission rules and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl auth whoami -o jsonpath={.status.userInfo.username}`
  - `kubectl auth whoami -o jsonpath={.status.userInfo.groups}`
  - `kubectl auth can-i list nodes`
  - `kubectl auth can-i list namespaces`
  - `kubectl auth can-i list pods --all-namespaces`
  - `kubectl auth can-i list events --all-namespaces`
  - ... and 4 more (see `--help`)
- **Another example:** `./scripts/02-cluster/check-cluster-permissions.sh --output json`

### `check-metrics-server`

Check that the resource metrics API (Metrics Server) is installed and answering.

Prometheus is like the store's activity records: every few seconds it writes down numbers such as queue length and sales per till. This script inspects the Prometheus metrics and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get apiservice v1beta1.metrics.k8s.io -o name`
  - `kubectl get apiservice v1beta1.metrics.k8s.io -o go-template=<fields>`
  - `kubectl top nodes`
- **Another example:** `./scripts/02-cluster/check-metrics-server.sh --output json`

### `get-ingress-classes`

List IngressClasses and which one is the default.

An Ingress or Gateway is like the main entrance of the store with a greeter who sends each customer to the right department. This script reads the current ingress rules and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get ingressclasses [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/11-networking/get-ingress-classes.sh --output json`

### `get-storage-classes`

List StorageClasses with provisioner, reclaim policy and which one is the default.

A StorageClass is a kind of shelf you can order from the warehouse: fast and expensive, slow and cheap, shared or private. A claim names the class it wants; the class decides how the disk is made and what happens to it when the claim is deleted.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get storageclasses [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/12-storage/get-storage-classes.sh --output json`

## 12. Expected output

| Script | What you should see |
|---|---|
| `get-cluster-info` | The URL of the Kubernetes control plane and of core add-ons such as CoreDNS. |
| `get-cluster-version` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-cluster-capacity` | A table with one row per item. Columns: NODE, CPU, CPU-ALLOCATABLE, MEMORY, MEMORY-ALLOCATABLE, PODS, EPHEMERAL-STORAGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-cluster-storage-info` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-cluster-network-info` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-cluster-addons` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-cluster-permissions` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-metrics-server` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-ingress-classes` | A table with one row per item. Columns: NAME, CONTROLLER, DEFAULT, PARAMETERS, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-storage-classes` | A table with one row per item. Columns: NAME, PROVISIONER, DEFAULT, RECLAIM-POLICY, BINDING-MODE, EXPANSION, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/02-cluster/get-cluster-health.sh` - Check the health endpoints of the API server, the nodes and the core add-ons.
- `./scripts/02-cluster/check-cluster-permissions.sh` - Check which cluster-wide reads your account may perform.
- `./scripts/02-cluster/check-core-dns.sh` - Check that CoreDNS is running and that its Service has endpoints.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Assuming a LoadBalancer Service gets an address. | Only where a load balancer exists. Check with `check-loadbalancer-status`; otherwise use NodePort or port-forward. |
| Assuming a default storage class. | Look at `get-storage-classes`. Without one, volumes stay Pending. |
| Reading "scheduler not accessible" as an error. | On managed clusters that is normal. The report says "not accessible", which is different from "failed". |
| Installing cluster-wide parts without asking. | Istio, KEDA and cert-manager add custom resource definitions for everyone. Agree with the cluster owner first. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| You are not sure what you may do. | `check-cluster-permissions` |
| Volumes stay Pending. | `diagnose-pvc` |
| No address for the gateway. | `diagnose-loadbalancer` |
| The cluster looks unhealthy. | `diagnose-cluster` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- Ask for the smallest role that does the job; `manifests/rbac/` has ready-made roles.
- Do not disable admission policies to make an installation pass; fix the workload instead.
- In a shared cluster, name your namespace on every command.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo --dry-run` - Remove what the complete demonstration installed - by default only in the demonstration namespace.

## 18. Official links

- <https://kubernetes.io/docs/reference/access-authn-authz/rbac/>
- <https://kubernetes.io/docs/concepts/cluster-administration/>
- <https://kubernetes.io/docs/concepts/overview/components/>
- <https://kubernetes.io/docs/tasks/debug/debug-cluster/>
- <https://kubernetes.io/docs/reference/using-api/health-checks/>
- <https://kubernetes.io/docs/concepts/services-networking/>
- <https://kubernetes.io/docs/concepts/services-networking/network-policies/>
- <https://gateway-api.sigs.k8s.io/>
- <https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/>
- <https://kubernetes.io/docs/concepts/storage/persistent-volumes/>

---

Next: [Script Reference](10-Script-Reference.md) - Back to the [list of guides](README.md).
