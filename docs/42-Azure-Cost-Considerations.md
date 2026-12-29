# Azure Cost Considerations

> What costs money on Azure when you run the demonstration, how to see it, and how not to leave it running.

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

On Azure you pay for what exists, by the hour: virtual machines (the nodes), disks, public IP addresses, load balancers, the container registry, log storage. The demonstration can create several of these.

## 2. Why it matters

A test cluster that is forgotten over a holiday can cost more than the whole project. Most surprise bills come from a few things that were created in seconds and never deleted.

## 3. How it works

The toolkit itself **creates no Azure resources**. But Kubernetes does, when you ask for certain objects: a Service of type LoadBalancer creates a public IP and load balancer rules; a PersistentVolumeClaim creates a managed disk; more replicas can make the cluster autoscaler add nodes.

Scripts that may lead to charges say so in their help under SAFETY. The AKS scripts show what exists: node pools and their sizes, load balancers, public IPs, disks.

## 4. Grocery store analogy

Your Azure account is like the head-office badge that lets you into the stores your company owns.

## 5. School analogy

Your Azure account is like the district staff badge that lets you into the schools you work for.

## 6. Architecture diagram

**Azure AKS networking**

```mermaid
flowchart TB
  I["Internet"] --> PIP["Azure public IP"]
  PIP --> ALB["Azure Load Balancer"]
  subgraph VNET["Virtual network"]
    subgraph SUB["Node subnet"]
      ALB --> GW["Istio ingress gateway pods"]
      GW --> PODS["Application pods"]
    end
  end
  PODS --> ACR["Azure Container Registry (image pull)"]
  PODS --> KV["Azure Key Vault (optional)"]
  AAD["Microsoft Entra ID"] -. "who may use kubectl" .-> API["AKS API server (managed)"]
  API --> SUB
```

All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).

## 7. Prerequisites

- Azure CLI, signed in, with read access to the resource group.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. See what you have: `get-aks-node-pools`, `get-aks-loadbalancers`, `get-aks-public-ips`.
2. See the volumes: `get-persistent-volume-claims` and `get-aks-storage-classes`.
3. Prefer the cheap way to reach a service: `port-forward-service` instead of a public load balancer.
4. After testing: `cleanup-complete-demo`, then check again that load balancers and disks are gone.
5. Stopping or deleting the cluster itself is done in Azure, by you.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `AZURE_SUBSCRIPTION_ID` | `(empty)` | Subscription that is billed. |
| `AZURE_RESOURCE_GROUP` | `(empty)` | Resource group of the cluster. |
| `AZURE_AKS_CLUSTER` | `(empty)` | Cluster name. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| List the node pools of an AKS cluster with size, count, autoscaling and version | `./scripts/19-azure-aks/get-aks-node-pools.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-node-pools.bat --resource-group rg-demo --cluster aks-demo` |
| Show how many nodes and pods each node pool can hold and how the cluster autoscaler is set | `./scripts/19-azure-aks/get-aks-node-pool-capacity.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-node-pool-capacity.bat --resource-group rg-demo --cluster aks-demo` |
| List the Azure load balancers of an AKS cluster and the Kubernetes Services that use them | `./scripts/19-azure-aks/get-aks-loadbalancers.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-loadbalancers.bat --resource-group rg-demo --cluster aks-demo` |
| List the public IP addresses in the node resource group of an AKS cluster | `./scripts/19-azure-aks/get-aks-public-ips.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-public-ips.bat --resource-group rg-demo --cluster aks-demo` |
| List the storage classes of an AKS cluster and explain the built-in Azure ones | `./scripts/19-azure-aks/get-aks-storage-classes.sh` | `scripts\19-azure-aks\get-aks-storage-classes.bat` |
| List PersistentVolumeClaims with status, bound volume, size and storage class | `./scripts/12-storage/get-persistent-volume-claims.sh --namespace demo` | `scripts\12-storage\get-persistent-volume-claims.bat --namespace demo` |
| Show whether managed Prometheus, Container insights and managed Grafana are connected to an AKS cluster | `./scripts/19-azure-aks/get-aks-monitoring-status.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-monitoring-status.bat --resource-group rg-demo --cluster aks-demo` |
| Produce one report about an AKS cluster (Azure settings, add-ons, identity, network and the view from kubectl) | `./scripts/19-azure-aks/generate-aks-report.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\generate-aks-report.bat --resource-group rg-demo --cluster aks-demo` |

## 11. Explanation of every command

### `get-aks-node-pools`

List the node pools of an AKS cluster with size, count, autoscaling and version.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script reads the current AKS clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az aks nodepool list --resource-group=<resource-group> --cluster-name=<cluster> --query [].{name:name,mode:mode,vmSize:vmSize,count:count,autoscale:enableAutoScaling,min:minCount,max:maxCount,version:orchestratorVersion,os:osSku,priority:scaleSetPriority,zones:availabilityZones,state:provisioningState}`
- **Another example:** `./scripts/19-azure-aks/get-aks-node-pools.sh --resource-group rg-demo --cluster aks-demo --output json`

### `get-aks-node-pool-capacity`

Show how many nodes and pods each node pool can hold and how the cluster autoscaler is set.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script reads the current AKS clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az aks nodepool list --resource-group=<resource-group> --cluster-name=<cluster> --query [].{name:name,vmSize:vmSize,nodes:count,minNodes:minCount,maxNodes:maxCount,autoscale:enableAutoScaling,maxPodsPerNode:maxPods,osDiskGB:osDiskSizeGb,zones:availabilityZones}`
- **Another example:** `./scripts/19-azure-aks/get-aks-node-pool-capacity.sh --resource-group rg-demo --cluster aks-demo --output json`

### `get-aks-loadbalancers`

List the Azure load balancers of an AKS cluster and the Kubernetes Services that use them.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script reads the current AKS clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query nodeResourceGroup -o tsv`
  - `az network lb list --resource-group=<noderg> --query [].[name,sku.name] -o tsv`
  - `kubectl get services --all-namespaces -o go-template=<fields>`
- **Another example:** `./scripts/19-azure-aks/get-aks-loadbalancers.sh --resource-group rg-demo --cluster aks-demo --output json`

### `get-aks-public-ips`

List the public IP addresses in the node resource group of an AKS cluster.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script reads the current AKS clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query nodeResourceGroup -o tsv`
  - `az network public-ip list --resource-group=<noderg> --query [].{name:name,address:ipAddress,sku:sku.name,allocation:publicIPAllocationMethod,zones:zones,dnsName:dnsSettings.fqdn}`
- **Another example:** `./scripts/19-azure-aks/get-aks-public-ips.sh --resource-group rg-demo --cluster aks-demo --output json`

### `get-aks-storage-classes`

List the storage classes of an AKS cluster and explain the built-in Azure ones.

Persistent storage is like the stock room: what is put there is still there tomorrow, even when the staff changes. This script reads the current volumes and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get storageclasses -o go-template=<fields>`
- **Another example:** `./scripts/19-azure-aks/get-aks-storage-classes.sh --output json`

### `get-persistent-volume-claims`

List PersistentVolumeClaims with status, bound volume, size and storage class.

Persistent storage is like the stock room: what is put there is still there tomorrow, even when the staff changes. This script reads the current volumes and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `kubectl get persistentvolumeclaims [--selector=<selector>] -o go-template=<columns>`
- **Another example:** `./scripts/12-storage/get-persistent-volume-claims.sh --namespace demo --output json`

### `get-aks-monitoring-status`

Show whether managed Prometheus, Container insights and managed Grafana are connected to an AKS cluster.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script reads the current AKS clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query azureMonitorProfile.metrics.enabled -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query addonProfiles.omsagent.enabled -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query addonProfiles.omsagent.config.logAnalyticsWorkspaceResourceID -o tsv`
  - `kubectl get daemonsets,deployments --namespace=kube-system --selector=rsName=ama-metrics -o go-template=<fields>`
  - `kubectl get daemonsets,deployments --namespace=kube-system --selector=component=ama-logs-agent -o go-template=<fields>`
- **Another example:** `./scripts/19-azure-aks/get-aks-monitoring-status.sh --resource-group rg-demo --cluster aks-demo --output json`

### `generate-aks-report`

Produce one report about an AKS cluster (Azure settings, add-ons, identity, network and the view from kubectl).

A report is like the end-of-day summary for the manager: the important numbers on one page. This script collects information about the reports and writes a report you can save or share.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `az account show --query name -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query provisioningState -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query powerState.code -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query location -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query kubernetesVersion -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query sku.tier -o tsv`
  - ... and 17 more (see `--help`)
- **Another example:** `./scripts/19-azure-aks/generate-aks-report.sh --resource-group rg-demo --cluster aks-demo --output html --output-file ./output/aks-report.html`

## 12. Expected output

| Script | What you should see |
|---|---|
| `get-aks-node-pools` | The requested information on standard output. Progress and hints go to standard error. |
| `get-aks-node-pool-capacity` | The requested information on standard output. Progress and hints go to standard error. |
| `get-aks-loadbalancers` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-aks-public-ips` | The requested information on standard output. Progress and hints go to standard error. |
| `get-aks-storage-classes` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-persistent-volume-claims` | A table with one row per item. Columns: NAMESPACE, NAME, STATUS, VOLUME, REQUESTED, CAPACITY, ACCESS-MODES, STORAGECLASS, AGE. With --output json, yaml, csv, markdown or html the same rows are printed in that format. |
| `get-aks-monitoring-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `generate-aks-report` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/19-azure-aks/get-aks-loadbalancers.sh --resource-group rg-demo --cluster aks-demo` - List the Azure load balancers of an AKS cluster and the Kubernetes Services that use them.
- `./scripts/19-azure-aks/get-aks-public-ips.sh --resource-group rg-demo --cluster aks-demo` - List the public IP addresses in the node resource group of an AKS cluster.
- `./scripts/12-storage/get-persistent-volume-claims.sh --namespace demo` - List PersistentVolumeClaims with status, bound volume, size and storage class.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| A LoadBalancer Service for every application. | One gateway with one address serves all hosts. |
| Deleting the namespace and thinking the disks are gone. | It depends on the reclaim policy of the storage class. Check `get-persistent-volumes`. |
| Leaving monitoring add-ons collecting logs. | Log storage is billed by volume. Look at `get-aks-monitoring-status`. |
| Large node sizes for a demonstration. | The demonstration needs about 8 GB of memory in total. Two or three small nodes are enough. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| You do not know what is running. | `generate-aks-report` |
| Public addresses are left over. | `get-aks-public-ips` |
| Disks are left over. | `get-persistent-volumes` |
| The cluster grew by itself. | `get-aks-node-pool-status` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The toolkit never creates, resizes or deletes Azure infrastructure, and never changes subscriptions, identities or role assignments.
- A public IP is also a door. Fewer public addresses means lower cost and less to defend.
- Use budgets and alerts in Azure Cost Management; the toolkit does not replace them.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Azure prices change and depend on region and agreement: use the Azure pricing calculator for numbers. This guide names what is billed, not how much.

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo --dry-run` - Remove what the complete demonstration installed - by default only in the demonstration namespace.

## 18. Official links

- <https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-acm-create-budgets>
- <https://learn.microsoft.com/azure/aks/best-practices-cost>
- <https://azure.microsoft.com/pricing/calculator/>
- <https://learn.microsoft.com/azure/aks/free-standard-pricing-tiers>
- <https://learn.microsoft.com/azure/aks/>
- <https://learn.microsoft.com/cli/azure/aks>
- <https://learn.microsoft.com/azure/aks/concepts-identity>
- <https://azure.github.io/kubelogin/>
- <https://kubernetes.io/docs/concepts/storage/persistent-volumes/>
- <https://kubernetes.io/docs/concepts/storage/storage-classes/>

---

Next: [Disaster Recovery](43-Disaster-Recovery.md) - Back to the [list of guides](README.md).
