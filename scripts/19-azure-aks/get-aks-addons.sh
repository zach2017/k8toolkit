#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-aks-addons.sh - List the add-ons and managed features that are enabled on an AKS cluster.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : ./get-aks-addons.sh --help
#
# Generated from registry/19-azure-aks.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-aks-addons'
TK_PURPOSE='List the add-ons and managed features that are enabled on an AKS cluster.'
TK_DEPS='az'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-aks-addons  (version 1.0.0, category 19-azure-aks)

PURPOSE
  List the add-ons and managed features that are enabled on an AKS cluster.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script reads the current AKS clusters and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current AKS clusters.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-aks-addons.sh [OPTIONS]
  Windows       get-aks-addons.bat [OPTIONS]
  PowerShell    .\get-aks-addons.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --resource-group VALUE
                        Azure resource group [default: profile
                        AZURE_RESOURCE_GROUP]
  --cluster VALUE       AKS cluster name [default: profile
                        AZURE_AKS_CLUSTER]
  --fail-on-warning     Return exit code 20 when warnings are found
  --subscription VALUE  Azure subscription name or ID [default: profile
                        AZURE_SUBSCRIPTION_ID]
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
  --output-file VALUE   Save the result to this file
  --help, -h, /?        Show this help and exit
  --version             Show the script version and exit
  --examples            Show usage examples and exit
  --explain             Explain what the script does and exit
  --profile VALUE       Configuration profile (kind, aks, generic, ...)
  --verbose             Show additional details
  --debug               Show diagnostic information (commands that run)
  --no-color            Disable terminal colors
  --non-interactive     Never prompt; fail instead of asking

EXAMPLES
  Linux/macOS
    ./get-aks-addons.sh --resource-group rg-demo --cluster aks-demo
    ./get-aks-addons.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    get-aks-addons.bat --resource-group rg-demo --cluster aks-demo
    get-aks-addons.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks addon list --resource-group=<resource-group> --name=<cluster> --query [].[name,enabled] -o
  tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query serviceMeshProfile.mode -o
  tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  serviceMeshProfile.istio.revisions -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  workloadAutoScalerProfile.keda.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  workloadAutoScalerProfile.verticalPodAutoscaler.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  azureMonitorProfile.metrics.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  securityProfile.workloadIdentity.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  storageProfile.diskCsiDriver.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  storageProfile.fileCsiDriver.enabled -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  storageProfile.snapshotController.enabled -o tsv

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Empty or 'None' values mean the feature is not enabled.
  Enabling an add-on is an Azure management operation (and can cost money);
  this toolkit does not do it.

REQUIRED DEPENDENCIES
  az

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): az not found on PATH.
  - Authentication failure (exit 10): the Azure CLI is not signed in.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-azure-login; then azure-login if the session expired.

RELATED SCRIPTS
  get-aks-istio-status, get-aks-keda-status, get-aks-monitoring-status,
  get-cluster-addons

EXIT CODES
  0   Success
  1   General error
  2   Invalid arguments
  3   Missing prerequisite
  4   Cluster unavailable
  5   Permission denied
  6   Resource missing
  7   Timeout
  8   Validation failure
  9   Deployment failure
  10  Authentication failure
  11  Network failure
  12  TLS or certificate failure
  13  Helm failure
  14  Configuration failure
  15  Health check failure
  16  Unsupported operation
  17  Resource conflict
  18  User cancellation
  19  Partial success
  20  Warning promoted to failure
  130 Interrupted with Ctrl+C

DOCUMENTATION
  docs/08-Azure-AKS-Guide.md
  https://learn.microsoft.com/azure/aks/
  https://learn.microsoft.com/cli/azure/aks
  https://learn.microsoft.com/azure/aks/concepts-identity
  https://azure.github.io/kubelogin/
============================================================
TK_HELP_EOF

tk_begin
tk_arg resource-group value '@CFG:AZURE_RESOURCE_GROUP' 'azname' 0 'Azure resource group'
tk_arg cluster value '@CFG:AZURE_AKS_CLUSTER' 'azname' 0 'AKS cluster name'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg subscription value '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local _i _k _v
  tk_require resource-group cluster
  tk_lreport 'AKS add-ons and managed features'
  tk_field Cluster "${OPT_RESOURCE_GROUP}/${OPT_CLUSTER}"
  tk_evidence Add-ons az aks addon list "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query '[].[name,enabled]' -o tsv
  tk_show 'Istio service mesh add-on' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query serviceMeshProfile.mode -o tsv
  tk_show 'Istio revisions' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query serviceMeshProfile.istio.revisions -o tsv
  tk_show 'KEDA add-on' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query workloadAutoScalerProfile.keda.enabled -o tsv
  tk_show 'Vertical Pod Autoscaler add-on' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query workloadAutoScalerProfile.verticalPodAutoscaler.enabled -o tsv
  tk_show 'Managed Prometheus (Azure Monitor metrics)' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query azureMonitorProfile.metrics.enabled -o tsv
  tk_show 'Workload identity' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query securityProfile.workloadIdentity.enabled -o tsv
  tk_show 'Azure Disk CSI driver' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query storageProfile.diskCsiDriver.enabled -o tsv
  tk_show 'Azure Files CSI driver' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query storageProfile.fileCsiDriver.enabled -o tsv
  tk_show 'Snapshot controller' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query storageProfile.snapshotController.enabled -o tsv
  tk_infoline 'When AKS manages Istio or KEDA, the toolkit'\''s install-istio-* and install-keda scripts refuse to install a second copy.'
  tk_endreport
}

tk_run main
