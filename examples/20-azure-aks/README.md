# Example 20: The same platform on Azure AKS

## What you will learn

How to sign in, get credentials, check what AKS already manages (Istio, KEDA), and use Azure Container Registry - without creating paid resources.

## Picture it

**In a grocery store:** A branch in a shopping centre: the centre provides the building, guards and electricity (managed services). You check what is already there before you bring your own.

**In a school:** A school that rents its building: heating and caretaker come with the rent. You do not install a second heating system by accident.

## What you need

- Azure CLI (az)
- kubelogin
- an existing AKS cluster and resource group

Use a test cluster. The examples create and delete things in the namespace you name; never point them at production.

## The five steps

Run them in order, from this folder. Every step accepts `--profile`, `--namespace`, `--context`, `--dry-run` and `--help`.

| Step | Linux and macOS | Windows |
|---|---|---|
| Check what the example needs | `./01-check-prerequisites.sh --profile kind --namespace demo` | `01-check-prerequisites.bat --profile kind --namespace demo` |
| Set up | `./02-setup.sh --profile kind --namespace demo` | `02-setup.bat --profile kind --namespace demo` |
| Verify | `./03-verify.sh --profile kind --namespace demo` | `03-verify.bat --profile kind --namespace demo` |
| Test | `./04-test.sh --profile kind --namespace demo` | `04-test.bat --profile kind --namespace demo` |
| Clean up | `./05-cleanup.sh --profile kind --namespace demo` | `05-cleanup.bat --profile kind --namespace demo` |

Preview first: add `--dry-run` to the setup and cleanup steps. Scripts that only read run normally in a dry run; scripts that change something show what they would do.

If a step stops, read the message, fix the cause, and continue where it stopped: `./02-setup.sh --from 3`.

## What every step runs

An example is only a list. Each line is one script of the toolkit that you can also run by itself.

### Check what the example needs (`01-check-prerequisites`)

| Script | What it does |
|---|---|
| `check-prerequisites` | Check the required tools, their versions and (optionally) access to the cluster. |
| `check-azure-login` | Check whether the Azure CLI is signed in and which subscription is active. |
| `get-azure-account` | Show the signed-in Azure account and the active subscription. |

### Set up (`02-setup`)

| Script | What it does |
|---|---|
| `list-aks-clusters` | List the AKS clusters of the subscription or of one resource group. |
| `get-aks-cluster-info` | Show the main facts of an AKS cluster (version, region, tier, address, node resource group). |
| `get-aks-credentials` | Add the access details of an AKS cluster to your kubeconfig (or write them to a separate file). |

### Verify (`03-verify`)

| Script | What it does |
|---|---|
| `check-aks-connectivity` | Check every step between this computer and an AKS cluster (Azure sign-in, cluster state, kubeconfig, API server, permissions). |
| `get-aks-node-pools` | List the node pools of an AKS cluster with size, count, autoscaling and version. |
| `get-aks-istio-status` | Show whether AKS manages Istio on a cluster (the service mesh add-on) and how it is set up. |
| `get-aks-keda-status` | Show whether AKS manages KEDA on a cluster (the KEDA add-on). |

### Test (`04-test`)

| Script | What it does |
|---|---|
| `get-aks-network-profile` | Show the network settings of an AKS cluster (plugin, policy engine, address ranges, outbound type). |
| `check-aks-acr-integration` | Check that an AKS cluster can pull images from an Azure Container Registry. |
| `get-aks-storage-classes` | List the storage classes of an AKS cluster and explain the built-in Azure ones. |

### Clean up (`05-cleanup`)

| Script | What it does |
|---|---|
| `get-deployment-inventory` | Show what this toolkit has installed in the current cluster, and for which demonstration. |

The exact arguments are in the `.steps` files next to this page. Help for any script: `scripts/42-testing/get-script-help.sh --name SCRIPT` (Windows: `get-script-help.bat --name SCRIPT`).

## What you should see

You see the cluster, its node pools and add-ons. Nothing in Azure is created, changed or deleted by this example; get-aks-credentials writes one context into your kubeconfig.

## If something goes wrong

| Run this | It tells you |
|---|---|
| `diagnose-aks` | Diagnose an Azure AKS cluster from the Azure side - provisioning state, power state, node pools and available upgrades. |
| `check-aks-private-cluster` | Show whether an AKS cluster is private and check that its API address resolves and is reachable from here. |
| `get-aks-diagnostics` | Show the last Azure operation on an AKS cluster and where its diagnostic logs are sent. |

More: [docs/33-Troubleshooting.md](../../docs/33-Troubleshooting.md) and [docs/34-Common-Errors.md](../../docs/34-Common-Errors.md).

## Clean up

This example creates nothing in the cluster. `05-cleanup` shows the toolkit's inventory, so you can see that nothing was left behind.

## Read more

- [docs/08-Azure-AKS-Guide.md](../../docs/08-Azure-AKS-Guide.md)
- [docs/45-Hands-On-Labs.md](../../docs/45-Hands-On-Labs.md) - the same examples as guided exercises
- [SCRIPT-INDEX.html](../../SCRIPT-INDEX.html) - every script, searchable offline
