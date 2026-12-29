# Azure AKS Guide

> Use the toolkit with Azure Kubernetes Service: sign in, get credentials, respect what Azure already manages, and know what costs money.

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

AKS is Kubernetes run by Azure. Azure looks after the control plane; you look after your workloads. Around it are other Azure services: a registry for images (ACR), a key vault, load balancers and identities.

## 2. Why it matters

On AKS some things are already there. Azure can manage Istio and KEDA for you as add-ons. Installing a second copy next to them causes hard-to-find faults. And many Azure resources cost money from the minute they exist.

## 3. How it works

You sign in with `az`. `get-aks-credentials` writes a context for the cluster into your kubeconfig - only when you ask for it. From then on the normal scripts work.

The AKS scripts are read-only unless their name says otherwise. They show the cluster, node pools, network, identity and add-ons. `get-aks-istio-status` and `get-aks-keda-status` tell you whether Azure already manages those parts.

## 4. Grocery store analogy

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments.

## 5. School analogy

AKS is like a school building run by the district: they run the office, you run the classes.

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

- Azure CLI (`az`) and `kubelogin`.
- An existing AKS cluster and the right to read it.
- For images: an Azure Container Registry the cluster may pull from.

Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\00-prerequisites\check-prerequisites.bat`).

## 8. Installation steps

1. Check the tools: `check-prerequisites` with `--for aks`.
2. Sign in: `azure-login` (opens the normal Azure sign-in; the toolkit never sees your password).
3. Create the profile: `initialize-config` with `--name aks`, then set AZURE_RESOURCE_GROUP, AZURE_AKS_CLUSTER and AZURE_CONTAINER_REGISTRY.
4. Get credentials: `get-aks-credentials`.
5. Look before you install: `get-aks-addons`, `get-aks-istio-status`, `get-aks-keda-status`.
6. Check image pulls: `check-aks-acr-integration`.

Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.

## 9. Configuration

Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.

| Setting | Built-in default | Meaning |
|---|---|---|
| `AZURE_SUBSCRIPTION_ID` | `(empty)` | Subscription to use. Empty means the one that is active in `az`. |
| `AZURE_RESOURCE_GROUP` | `(empty)` | Resource group of the cluster. |
| `AZURE_AKS_CLUSTER` | `(empty)` | Name of the AKS cluster. |
| `AZURE_CONTAINER_REGISTRY` | `(empty)` | Name of the registry (without `.azurecr.io`). |
| `AZURE_KEY_VAULT` | `(empty)` | Optional key vault for secrets. |

Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.

## 10. Commands

Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.

| What you want | Linux and macOS | Windows |
|---|---|---|
| Check whether the Azure CLI is signed in and which subscription is active | `./scripts/19-azure-aks/check-azure-login.sh` | `scripts\19-azure-aks\check-azure-login.bat` |
| Show the signed-in Azure account and the active subscription | `./scripts/19-azure-aks/get-azure-account.sh` | `scripts\19-azure-aks\get-azure-account.bat` |
| List the AKS clusters of the subscription or of one resource group | `./scripts/19-azure-aks/list-aks-clusters.sh` | `scripts\19-azure-aks\list-aks-clusters.bat` |
| Show the main facts of an AKS cluster (version, region, tier, address, node resource group) | `./scripts/19-azure-aks/get-aks-cluster-info.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-cluster-info.bat --resource-group rg-demo --cluster aks-demo` |
| Add the access details of an AKS cluster to your kubeconfig (or write them to a separate file) | `./scripts/19-azure-aks/get-aks-credentials.sh --subscription Development --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-credentials.bat --subscription Development --resource-group rg-demo --cluster aks-demo` |
| List the node pools of an AKS cluster with size, count, autoscaling and version | `./scripts/19-azure-aks/get-aks-node-pools.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-node-pools.bat --resource-group rg-demo --cluster aks-demo` |
| List the add-ons and managed features that are enabled on an AKS cluster | `./scripts/19-azure-aks/get-aks-addons.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-addons.bat --resource-group rg-demo --cluster aks-demo` |
| Show whether AKS manages Istio on a cluster (the service mesh add-on) and how it is set up | `./scripts/19-azure-aks/get-aks-istio-status.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-istio-status.bat --resource-group rg-demo --cluster aks-demo` |
| Show whether AKS manages KEDA on a cluster (the KEDA add-on) | `./scripts/19-azure-aks/get-aks-keda-status.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\get-aks-keda-status.bat --resource-group rg-demo --cluster aks-demo` |
| Check that an AKS cluster can pull images from an Azure Container Registry | `./scripts/19-azure-aks/check-aks-acr-integration.sh --resource-group rg-demo --cluster aks-demo --registry myregistry` | `scripts\19-azure-aks\check-aks-acr-integration.bat --resource-group rg-demo --cluster aks-demo --registry myregistry` |
| Sign Docker in to an Azure Container Registry with your Azure CLI identity | `./scripts/19-azure-aks/login-acr.sh --registry myregistry` | `scripts\19-azure-aks\login-acr.bat --registry myregistry` |
| Produce one report about an AKS cluster (Azure settings, add-ons, identity, network and the view from kubectl) | `./scripts/19-azure-aks/generate-aks-report.sh --resource-group rg-demo --cluster aks-demo` | `scripts\19-azure-aks\generate-aks-report.bat --resource-group rg-demo --cluster aks-demo` |

## 11. Explanation of every command

### `check-azure-login`

Check whether the Azure CLI is signed in and which subscription is active.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script inspects the AKS clusters and tells you PASS or FAIL for each thing it looked at. It only looks; it never fixes.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az account show --query name -o tsv`
  - `az account show --query user.name -o tsv`
  - `az account show --query id -o tsv`
  - `az account show --query tenantId -o tsv`
  - `az account show --query environmentName -o tsv`
- **Another example:** `./scripts/19-azure-aks/check-azure-login.sh --output json`

### `get-azure-account`

Show the signed-in Azure account and the active subscription.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script reads the current AKS clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az account show --query {subscription:name,subscriptionId:id,tenantId:tenantId,user:user.name,userType:user.type,cloud:environmentName,state:state}`
- **Another example:** `./scripts/19-azure-aks/get-azure-account.sh --output json`

### `list-aks-clusters`

List the AKS clusters of the subscription or of one resource group.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script lists the AKS clusters that exist right now.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az aks list [--resource-group=<resource-group>] --query [].{name:name,resourceGroup:resourceGroup,location:location,kubernetesVersion:kubernetesVersion,state:provisioningState,power:powerState.code,tier:sku.tier}`
- **Another example:** `./scripts/19-azure-aks/list-aks-clusters.sh --resource-group rg-demo`

### `get-aks-cluster-info`

Show the main facts of an AKS cluster (version, region, tier, address, node resource group).

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script reads the current AKS clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query {name:name,location:location,kubernetesVersion:kubernetesVersion,state:provisioningState,power:powerState.code,tier:sku.tier,supportPlan:supportPlan,fqdn:fqdn,privateCluster:apiServerAccessProfile.enablePrivateCluster,nodeResourceGroup:nodeResourceGroup,upgradeChannel:autoUpgradeProfile.upgradeChannel}`
- **Another example:** `./scripts/19-azure-aks/get-aks-cluster-info.sh --subscription Development --resource-group rg-demo --cluster aks-demo --output json`

### `get-aks-credentials`

Add the access details of an AKS cluster to your kubeconfig (or write them to a separate file).

kubectl needs an address card for every cluster it talks to: where the cluster is and how to prove who you are. This script asks Azure for that card and files it in your kubeconfig. It does not contain your password - on clusters with Microsoft Entra ID it tells kubectl to ask Azure for a short-lived token.

- **Kind of operation:** changes the cluster (preview with `--dry-run`)
- **What it runs for you:**
  - `az aks get-credentials --resource-group=<resource-group> --name=<cluster> --file=<file> [--context=<context-name>] [--overwrite-existing] [--admin] [--subscription=<subscription>] --only-show-errors`
  - `az aks get-credentials --resource-group=<resource-group> --name=<cluster> [--context=<context-name>] [--overwrite-existing] [--admin] [--subscription=<subscription>] --only-show-errors`
- **Another example:** `./scripts/19-azure-aks/get-aks-credentials.sh --resource-group rg-demo --cluster aks-demo --file ./output/aks-demo.kubeconfig`

### `get-aks-node-pools`

List the node pools of an AKS cluster with size, count, autoscaling and version.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script reads the current AKS clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az aks nodepool list --resource-group=<resource-group> --cluster-name=<cluster> --query [].{name:name,mode:mode,vmSize:vmSize,count:count,autoscale:enableAutoScaling,min:minCount,max:maxCount,version:orchestratorVersion,os:osSku,priority:scaleSetPriority,zones:availabilityZones,state:provisioningState}`
- **Another example:** `./scripts/19-azure-aks/get-aks-node-pools.sh --resource-group rg-demo --cluster aks-demo --output json`

### `get-aks-addons`

List the add-ons and managed features that are enabled on an AKS cluster.

AKS is like renting a fully managed store building from Microsoft: they run the manager's office (control plane), you run the departments. This script reads the current AKS clusters and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az aks addon list --resource-group=<resource-group> --name=<cluster> --query [].[name,enabled] -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query serviceMeshProfile.mode -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query serviceMeshProfile.istio.revisions -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query workloadAutoScalerProfile.keda.enabled -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query workloadAutoScalerProfile.verticalPodAutoscaler.enabled -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query azureMonitorProfile.metrics.enabled -o tsv`
  - ... and 4 more (see `--help`)
- **Another example:** `./scripts/19-azure-aks/get-aks-addons.sh --resource-group rg-demo --cluster aks-demo --output json`

### `get-aks-istio-status`

Show whether AKS manages Istio on a cluster (the service mesh add-on) and how it is set up.

Istio is like the internal traffic and security system of the store: it guides every trolley and checks every badge between departments. This script reads the current Istio components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query serviceMeshProfile.mode -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query serviceMeshProfile.istio.revisions -o tsv`
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query serviceMeshProfile.istio.components.ingressGateways[].[mode,enabled] -o tsv`
  - `kubectl get deployments --namespace=aks-istio-system -o go-template=<fields>`
  - `kubectl get deployments --namespace=aks-istio-ingress -o go-template=<fields>`
- **Another example:** `./scripts/19-azure-aks/get-aks-istio-status.sh --resource-group rg-demo --cluster aks-demo --output json`

### `get-aks-keda-status`

Show whether AKS manages KEDA on a cluster (the KEDA add-on).

KEDA is like the supervisor who calls extra cashiers when the queue gets long and sends them home when it is quiet - even down to zero. This script reads the current KEDA components and shows them, so you can see what exists and how it is doing.

- **Kind of operation:** reads only
- **What it runs for you:**
  - `az aks show --resource-group=<resource-group> --name=<cluster> --query workloadAutoScalerProfile.keda.enabled -o tsv`
  - `kubectl get deployments --namespace=kube-system --selector=app.kubernetes.io/part-of=keda-operator -o go-template=<fields>`
- **Another example:** `./scripts/19-azure-aks/get-aks-keda-status.sh --resource-group rg-demo --cluster aks-demo --output json`

### `check-aks-acr-integration`

Check that an AKS cluster can pull images from an Azure Container Registry.

A node that wants to pull an image is like a delivery driver at the warehouse gate: the gate must be findable (DNS), reachable (network), and the driver needs a pass (the kubelet identity with the AcrPull role). This script lets AKS test all three from inside the cluster.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az aks check-acr --resource-group=<resource-group> --name=<cluster> --acr=<registry>.azurecr.io [--subscription=<subscription>] --only-show-errors`

### `login-acr`

Sign Docker in to an Azure Container Registry with your Azure CLI identity.

Azure Container Registry is like your company's private warehouse for sealed boxes (images). This script signs this computer in.

- **Kind of operation:** works on this computer only
- **What it runs for you:**
  - `az acr login --name=<registry> [--subscription=<subscription>] --only-show-errors`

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
| `check-azure-login` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-azure-account` | The requested information on standard output. Progress and hints go to standard error. |
| `list-aks-clusters` | The requested information on standard output. Progress and hints go to standard error. |
| `get-aks-cluster-info` | The requested information on standard output. Progress and hints go to standard error. |
| `get-aks-credentials` | A banner on standard error that names the action, context, cluster and namespace. Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used. |
| `get-aks-node-pools` | The requested information on standard output. Progress and hints go to standard error. |
| `get-aks-addons` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-aks-istio-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `get-aks-keda-status` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |
| `check-aks-acr-integration` | The requested information on standard output. Progress and hints go to standard error. |
| `login-acr` | The requested information on standard output. Progress and hints go to standard error. |
| `generate-aks-report` | A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO]. Failed checks show the observed evidence, what it means and which scripts to run next. The last lines give the overall result and state that no resources were changed. |

Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.

## 13. Verification

These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.

- `./scripts/19-azure-aks/check-aks-connectivity.sh --resource-group rg-demo --cluster aks-demo` - Check every step between this computer and an AKS cluster (Azure sign-in, cluster state, kubeconfig, API server, permissions).
- `./scripts/19-azure-aks/get-aks-cluster-status.sh --resource-group rg-demo --cluster aks-demo` - Check that an AKS cluster is running, provisioned successfully and reachable with kubectl.
- `./scripts/19-azure-aks/check-aks-acr-integration.sh --resource-group rg-demo --cluster aks-demo --registry myregistry` - Check that an AKS cluster can pull images from an Azure Container Registry.

## 14. Common mistakes

| Mistake | What to do instead |
|---|---|
| Installing Istio or KEDA with Helm although AKS manages them. | Check with `get-aks-istio-status` and `get-aks-keda-status` first. The install scripts refuse when they find a managed installation. |
| Working in the wrong subscription. | Look at `get-azure-account`; pass `--subscription` or set AZURE_SUBSCRIPTION_ID. |
| Creating a LoadBalancer Service "just to test". | A public IP and load balancer rules cost money. Use `port-forward-service` for tests. |
| Using the admin credentials. | Use your own identity. `--admin` is only for emergencies and is logged. |

## 15. Troubleshooting

| What you see | Run this |
|---|---|
| `kubectl` asks to sign in again and again. | `convert-aks-kubeconfig` |
| The cluster cannot be reached from your network. | `check-aks-private-cluster` |
| Pods cannot pull from ACR. | `check-aks-acr-integration` |
| Something is wrong and you need the whole picture. | `diagnose-aks` |

The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).

## 16. Security considerations

- The toolkit never creates, changes or deletes Azure infrastructure, subscriptions, identities, role assignments or node pools.
- Operations that may cost money say so in their help under SAFETY.
- Use Microsoft Entra ID and Azure RBAC for access; do not share kubeconfig files.

The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.

## 17. Cleanup

Azure resources you created outside the toolkit (cluster, registry, public IPs) keep costing money until you delete them in Azure.

Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.

- `./scripts/46-demos/cleanup-complete-demo.sh --namespace demo --dry-run` - Remove what the complete demonstration installed - by default only in the demonstration namespace.
- `./scripts/19-azure-aks/azure-logout.sh --yes` - Sign out of the Azure CLI on this computer.

## 18. Official links

- <https://learn.microsoft.com/azure/aks/cluster-container-registry-integration>
- <https://learn.microsoft.com/azure/aks/keda-about>
- <https://learn.microsoft.com/azure/aks/istio-about>
- <https://learn.microsoft.com/azure/aks/>
- <https://learn.microsoft.com/cli/azure/aks>
- <https://learn.microsoft.com/azure/aks/concepts-identity>
- <https://azure.github.io/kubelogin/>

---

Next: [Generic Kubernetes Guide](09-Generic-Kubernetes-Guide.md) - Back to the [list of guides](README.md).
