#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-aks-acr-integration.sh - Check that an AKS cluster can pull images from an Azure Container Registry.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : ./check-aks-acr-integration.sh --help
#
# Generated from registry/19-azure-aks.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-aks-acr-integration'
TK_PURPOSE='Check that an AKS cluster can pull images from an Azure Container Registry.'
TK_DEPS='az kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-aks-acr-integration  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Check that an AKS cluster can pull images from an Azure Container
  Registry.

SIMPLE EXPLANATION
  A node that wants to pull an image is like a delivery driver at the
  warehouse gate: the gate must be findable (DNS), reachable (network), and
  the driver needs a pass (the kubelet identity with the AcrPull role). This
  script lets AKS test all three from inside the cluster.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-aks-acr-integration.sh [OPTIONS]
  Windows       check-aks-acr-integration.bat [OPTIONS]
  PowerShell    .\check-aks-acr-integration.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --resource-group VALUE
                        Azure resource group [default: profile
                        AZURE_RESOURCE_GROUP]
  --cluster VALUE       AKS cluster name [default: profile
                        AZURE_AKS_CLUSTER]
  --registry VALUE      Azure Container Registry name [default: profile
                        AZURE_CONTAINER_REGISTRY]
  --subscription VALUE  Azure subscription name or ID [default: profile
                        AZURE_SUBSCRIPTION_ID]
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./check-aks-acr-integration.sh --resource-group rg-demo --cluster aks-demo --registry myregistry
  Windows
    check-aks-acr-integration.bat --resource-group rg-demo --cluster aks-demo --registry myregistry

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  az aks check-acr --resource-group=<resource-group> --name=<cluster> --acr=<registry>.azurecr.io
  [--subscription=<subscription>] --only-show-errors

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  'az aks check-acr' runs a short-lived checking pod in the cluster and
  removes it again. It needs kubectl access to the cluster.
  Attaching a registry is a role assignment in Azure and is deliberately
  left to an explicit administrator action.

REQUIRED DEPENDENCIES
  az, kubectl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): az, kubectl not found on PATH.
  - Authentication failure (exit 10): the Azure CLI is not signed in.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-azure-login; then azure-login if the session expired.

RELATED SCRIPTS
  check-acr-access, diagnose-image-pull, get-aks-managed-identity,
  create-registry-secret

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
tk_arg registry value '@CFG:AZURE_CONTAINER_REGISTRY' 'azname' 0 'Azure Container Registry name'
tk_arg subscription value '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a
  tk_require resource-group cluster registry
  tk_note "Asking AKS to test the path from its nodes to ${OPT_REGISTRY}.azurecr.io (DNS, network, kubelet identity, AcrPull role)."
  a=(az aks check-acr "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" "--acr=${OPT_REGISTRY}.azurecr.io")
  [ -n "${OPT_SUBSCRIPTION}" ] && a+=("--subscription=${OPT_SUBSCRIPTION}")
  a+=(--only-show-errors)
  tk_run_cmd "${a[@]}"
  tk_note 'If the role check fails, the registry must be attached by an administrator: az aks update --attach-acr (a role assignment; this toolkit does not create it).'
}

tk_run main
