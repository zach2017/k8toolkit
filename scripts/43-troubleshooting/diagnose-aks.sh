#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-aks.sh - Diagnose an Azure AKS cluster from the Azure side - provisioning state, power state, node pools and available upgrades.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-aks.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-aks'
TK_PURPOSE='Diagnose an Azure AKS cluster from the Azure side - provisioning state, power state, node pools and available upgrades.'
TK_DEPS='az'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-aks  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose an Azure AKS cluster from the Azure side - provisioning state,
  power state, node pools and available upgrades.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script gathers evidence about the AKS clusters, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-aks.sh --resource-group VALUE --cluster VALUE [OPTIONS]
  Windows       diagnose-aks.bat --resource-group VALUE --cluster VALUE [OPTIONS]
  PowerShell    .\diagnose-aks.ps1 --resource-group VALUE --cluster VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --resource-group VALUE
                        Azure resource group of the cluster [default:
                        profile AZURE_RESOURCE_GROUP]
  --cluster VALUE       AKS cluster name [default: profile CLUSTER_NAME]

OPTIONAL ARGUMENTS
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
    ./diagnose-aks.sh --resource-group rg-demo --cluster aks-demo
    ./diagnose-aks.sh --subscription Development --resource-group rg-demo --cluster aks-demo --output json
  Windows
    diagnose-aks.bat --resource-group rg-demo --cluster aks-demo
    diagnose-aks.bat --subscription Development --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query=provisioningState
  --output=tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query=powerState.code
  --output=tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query=kubernetesVersion
  --output=tsv
  az aks nodepool list --resource-group=<resource-group> --cluster-name=<cluster>
  --query=[].[name,mode,count,vmSize,provisioningState,powerState.code] --output=tsv
  az aks nodepool list --resource-group=<resource-group> --cluster-name=<cluster>
  --query=[?provisioningState!=Succeeded].name --output=tsv
  az aks get-upgrades --resource-group=<resource-group> --name=<cluster>
  --query=controlPlaneProfile.upgrades[].kubernetesVersion --output=tsv

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Reads only: nothing in Azure is changed and no charges are created.
  Not signed in or no access shows as UNKNOWN, not as a failure
  (azure-login).
  For what happens INSIDE the cluster continue with diagnose-cluster after
  get-aks-credentials.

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
  get-aks-cluster-info, get-aks-node-pools, get-aks-activity-logs,
  get-aks-upgrade-versions, diagnose-cluster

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
TK_HELP_EOF

tk_begin
tk_arg resource-group value '@CFG:AZURE_RESOURCE_GROUP' 'azname' 1 'Azure resource group of the cluster'
tk_arg cluster value '@CFG:CLUSTER_NAME' 'azname' 1 'AKS cluster name'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg subscription value '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_lreport 'AKS diagnostic report'
  tk_field 'Resource group' "${OPT_RESOURCE_GROUP}"
  tk_field Cluster "${OPT_CLUSTER}"
  tk_check 'Azure knows the cluster and its last operation succeeded' eq Succeeded 15 'The provisioning state is not '\''Succeeded'\'': an update, scale or upgrade is running or has failed. A failed state often clears with a new '\''az aks update'\''; read the activity log first.' 'get-aks-activity-logs get-aks-cluster-info' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query=provisioningState --output=tsv
  tk_check 'The cluster is running' eq Running 15 'The cluster is stopped (az aks stop): the control plane and nodes are deallocated and nothing answers.' get-aks-cluster-info az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query=powerState.code --output=tsv
  tk_show 'Kubernetes version' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query=kubernetesVersion --output=tsv
  tk_evidence 'Node pools (name, mode, count, VM size, state, power)' az aks nodepool list "--resource-group=${OPT_RESOURCE_GROUP}" "--cluster-name=${OPT_CLUSTER}" '--query=[].[name,mode,count,vmSize,provisioningState,powerState.code]' --output=tsv
  tk_check 'Every node pool was provisioned successfully' empty '' 15 'Node pools whose last operation did not succeed.' 'get-aks-node-pools get-aks-activity-logs' az aks nodepool list "--resource-group=${OPT_RESOURCE_GROUP}" "--cluster-name=${OPT_CLUSTER}" '--query=[?provisioningState!=Succeeded].name' --output=tsv
  tk_evidence 'Upgrades that Azure offers' az aks get-upgrades "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" '--query=controlPlaneProfile.upgrades[].kubernetesVersion' --output=tsv
  tk_endreport
}

tk_run main
