#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-aks-managed-identity.sh - Show the managed identities of an AKS cluster (control plane and kubelet).
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : ./get-aks-managed-identity.sh --help
#
# Generated from registry/19-azure-aks.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-aks-managed-identity'
TK_PURPOSE='Show the managed identities of an AKS cluster (control plane and kubelet).'
TK_DEPS='az'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-aks-managed-identity  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Show the managed identities of an AKS cluster (control plane and kubelet).

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script reads the current AKS clusters and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current AKS clusters.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-aks-managed-identity.sh [OPTIONS]
  Windows       get-aks-managed-identity.bat [OPTIONS]
  PowerShell    .\get-aks-managed-identity.ps1 [OPTIONS]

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
    ./get-aks-managed-identity.sh --resource-group rg-demo --cluster aks-demo
    ./get-aks-managed-identity.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    get-aks-managed-identity.bat --resource-group rg-demo --cluster aks-demo
    get-aks-managed-identity.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query identity.type -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query identity.principalId -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  identityProfile.kubeletidentity.clientId -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  identityProfile.kubeletidentity.objectId -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  identityProfile.kubeletidentity.resourceId -o tsv

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  IDs are identifiers, not secrets. Role assignments are not listed or
  changed by this script.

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
  check-aks-workload-identity, check-aks-acr-integration,
  get-aks-oidc-issuer, check-aks-azure-rbac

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
  tk_lreport 'AKS managed identities'
  tk_field Cluster "${OPT_RESOURCE_GROUP}/${OPT_CLUSTER}"
  tk_show 'Control plane identity type' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query identity.type -o tsv
  tk_show 'Control plane principal ID (system-assigned)' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query identity.principalId -o tsv
  tk_show 'Kubelet identity client ID' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query identityProfile.kubeletidentity.clientId -o tsv
  tk_show 'Kubelet identity object ID' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query identityProfile.kubeletidentity.objectId -o tsv
  tk_show 'Kubelet identity resource' az aks show "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" --query identityProfile.kubeletidentity.resourceId -o tsv
  tk_section 'Which identity does what'
  tk_infoline 'Control plane identity: used by AKS itself to manage load balancers, disks and network resources.'
  tk_infoline 'Kubelet identity: used by the nodes to pull images. It needs the AcrPull role on your registry (check-aks-acr-integration).'
  tk_infoline 'Workload identity: lets ONE application act as its own Azure identity through its ServiceAccount (check-aks-workload-identity). Prefer it to sharing the kubelet identity.'
  tk_endreport
}

tk_run main
