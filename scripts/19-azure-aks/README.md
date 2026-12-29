# 19-azure-aks - Azure AKS

Work with an EXISTING Azure Kubernetes Service cluster: sign in, pick a
subscription, fetch credentials, and inspect the cluster, its node pools,
network, identities, add-ons, Azure Container Registry and Key Vault.

Almost every script here only READS. The few that change something say so
in their help: azure-login / azure-logout / set-azure-subscription change
the Azure CLI state on this computer, get-aks-credentials and
convert-aks-kubeconfig change your kubeconfig, and build-acr-image runs a
billable build in Azure. No script creates, resizes or deletes Azure
infrastructure, identities or role assignments.

Every task has three files: `name.sh` (Linux/macOS), `name.bat` (Windows Command Prompt) and
`name.ps1` (PowerShell, called by the `.bat`). All of them accept the same arguments.
Run any script with `--help` (or `/?` on Windows) to see its full help screen.

| Script | What it does | Changes the cluster? | Example |
|---|---|---|---|
| `check-azure-login` | Check whether the Azure CLI is signed in and which subscription is active. | No | `./check-azure-login.sh ` |
| `azure-login` | Sign in to Azure with the Azure CLI (browser or device code). | No | `./azure-login.sh ` |
| `azure-logout` | Sign out of the Azure CLI on this computer. | No | `./azure-logout.sh --yes` |
| `get-azure-account` | Show the signed-in Azure account and the active subscription. | No | `./get-azure-account.sh ` |
| `list-azure-subscriptions` | List the Azure subscriptions your account can use and which one is active. | No | `./list-azure-subscriptions.sh ` |
| `set-azure-subscription` | Make another subscription the active one for the Azure CLI on this computer. | No | `./set-azure-subscription.sh --subscription Development` |
| `list-azure-resource-groups` | List the resource groups of the subscription. | No | `./list-azure-resource-groups.sh ` |
| `list-aks-clusters` | List the AKS clusters of the subscription or of one resource group. | No | `./list-aks-clusters.sh ` |
| `get-aks-cluster-info` | Show the main facts of an AKS cluster (version, region, tier, address, node resource group). | No | `./get-aks-cluster-info.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-cluster-status` | Check that an AKS cluster is running, provisioned successfully and reachable with kubectl. | No | `./get-aks-cluster-status.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-cluster-version` | Show the Kubernetes version of the control plane and of every node pool. | No | `./get-aks-cluster-version.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-upgrade-versions` | List the Kubernetes versions an AKS cluster can be upgraded to. | No | `./get-aks-upgrade-versions.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-credentials` | Add the access details of an AKS cluster to your kubeconfig (or write them to a separate file). | Yes | `./get-aks-credentials.sh --subscription Development --resource-group rg-demo --cluster aks-demo` |
| `convert-aks-kubeconfig` | Convert AKS kubeconfig entries to sign in through kubelogin with your Azure CLI session. | Yes | `./convert-aks-kubeconfig.sh ` |
| `check-aks-connectivity` | Check every step between this computer and an AKS cluster (Azure sign-in, cluster state, kubeconfig, API server, permissions). | No | `./check-aks-connectivity.sh --resource-group rg-demo --cluster aks-demo` |
| `check-aks-private-cluster` | Show whether an AKS cluster is private and check that its API address resolves and is reachable from here. | No | `./check-aks-private-cluster.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-node-pools` | List the node pools of an AKS cluster with size, count, autoscaling and version. | No | `./get-aks-node-pools.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-node-pool-status` | Show the state of one node pool in Azure and of its nodes in Kubernetes. | No | `./get-aks-node-pool-status.sh --resource-group rg-demo --cluster aks-demo --node-pool nodepool1` |
| `get-aks-node-pool-capacity` | Show how many nodes and pods each node pool can hold and how the cluster autoscaler is set. | No | `./get-aks-node-pool-capacity.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-network-profile` | Show the network settings of an AKS cluster (plugin, policy engine, address ranges, outbound type). | No | `./get-aks-network-profile.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-loadbalancers` | List the Azure load balancers of an AKS cluster and the Kubernetes Services that use them. | No | `./get-aks-loadbalancers.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-public-ips` | List the public IP addresses in the node resource group of an AKS cluster. | No | `./get-aks-public-ips.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-managed-identity` | Show the managed identities of an AKS cluster (control plane and kubelet). | No | `./get-aks-managed-identity.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-oidc-issuer` | Show whether the OIDC issuer of an AKS cluster is enabled and its address. | No | `./get-aks-oidc-issuer.sh --resource-group rg-demo --cluster aks-demo` |
| `check-aks-workload-identity` | Check whether Azure workload identity is enabled and which ServiceAccounts use it. | No | `./check-aks-workload-identity.sh --resource-group rg-demo --cluster aks-demo` |
| `check-aks-azure-rbac` | Show how an AKS cluster signs users in and authorizes them (Entra ID, Azure RBAC, Kubernetes RBAC, local accounts). | No | `./check-aks-azure-rbac.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-addons` | List the add-ons and managed features that are enabled on an AKS cluster. | No | `./get-aks-addons.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-monitoring-status` | Show whether managed Prometheus, Container insights and managed Grafana are connected to an AKS cluster. | No | `./get-aks-monitoring-status.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-istio-status` | Show whether AKS manages Istio on a cluster (the service mesh add-on) and how it is set up. | No | `./get-aks-istio-status.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-keda-status` | Show whether AKS manages KEDA on a cluster (the KEDA add-on). | No | `./get-aks-keda-status.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-storage-classes` | List the storage classes of an AKS cluster and explain the built-in Azure ones. | No | `./get-aks-storage-classes.sh ` |
| `check-aks-disk-csi` | Check that the Azure Disk CSI driver is enabled and running. | No | `./check-aks-disk-csi.sh --resource-group rg-demo --cluster aks-demo` |
| `check-aks-file-csi` | Check that the Azure Files CSI driver is enabled and running. | No | `./check-aks-file-csi.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-diagnostics` | Show the last Azure operation on an AKS cluster and where its diagnostic logs are sent. | No | `./get-aks-diagnostics.sh --resource-group rg-demo --cluster aks-demo` |
| `get-aks-activity-logs` | List recent Azure activity-log entries for an AKS cluster (who changed what and whether it worked). | No | `./get-aks-activity-logs.sh --resource-group rg-demo --cluster aks-demo` |
| `list-acr-registries` | List the Azure Container Registries of the subscription. | No | `./list-acr-registries.sh ` |
| `get-acr-info` | Show the main settings of one Azure Container Registry. | No | `./get-acr-info.sh --registry myregistry` |
| `login-acr` | Sign Docker in to an Azure Container Registry with your Azure CLI identity. | No | `./login-acr.sh --registry myregistry` |
| `check-acr-access` | Check that an Azure Container Registry exists, is healthy and that you can read from it. | No | `./check-acr-access.sh --registry myregistry` |
| `check-aks-acr-integration` | Check that an AKS cluster can pull images from an Azure Container Registry. | No | `./check-aks-acr-integration.sh --resource-group rg-demo --cluster aks-demo --registry myregistry` |
| `build-acr-image` | Build a container image inside Azure Container Registry (no local Docker needed) and store it there. | Yes | `./build-acr-image.sh --registry myregistry --image grocery-api --tag 1.0.0 --file Dockerfile` |
| `push-acr-image` | Push a locally built image to an Azure Container Registry (signs Docker in first). | No | `./push-acr-image.sh --registry myregistry --image java-api-server --tag 1.0.0` |
| `list-acr-repositories` | List the image repositories of an Azure Container Registry. | No | `./list-acr-repositories.sh --registry myregistry` |
| `list-acr-tags` | List the tags of one image repository in an Azure Container Registry, newest first. | No | `./list-acr-tags.sh --registry myregistry --image java-api-server` |
| `get-azure-keyvault-info` | Show the main settings of an Azure Key Vault (never its secrets). | No | `./get-azure-keyvault-info.sh --key-vault kv-demo` |
| `check-keyvault-integration` | Check whether an AKS cluster can use Azure Key Vault through the Secrets Store CSI driver. | No | `./check-keyvault-integration.sh --resource-group rg-demo --cluster aks-demo --key-vault kv-demo` |
| `generate-aks-report` | Produce one report about an AKS cluster (Azure settings, add-ons, identity, network and the view from kubectl). | No | `./generate-aks-report.sh --resource-group rg-demo --cluster aks-demo` |

More: [docs/08-Azure-AKS-Guide.md](../../docs/08-Azure-AKS-Guide.md) and the full [script index](../../SCRIPT-INDEX.md).

Official documentation:

- <https://learn.microsoft.com/azure/aks/>
- <https://learn.microsoft.com/cli/azure/aks>
- <https://learn.microsoft.com/azure/aks/concepts-identity>
- <https://azure.github.io/kubelogin/>
