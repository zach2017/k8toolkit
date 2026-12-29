#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-aks-credentials.sh - Add the access details of an AKS cluster to your kubeconfig (or write them to a separate file).
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : CHANGE (modifies resources)
# Help      : ./get-aks-credentials.sh --help
#
# Generated from registry/19-azure-aks.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-aks-credentials'
TK_PURPOSE='Add the access details of an AKS cluster to your kubeconfig (or write them to a separate file).'
TK_DEPS='az kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-aks-credentials  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Add the access details of an AKS cluster to your kubeconfig (or write them
  to a separate file).

SIMPLE EXPLANATION
  kubectl needs an address card for every cluster it talks to: where the
  cluster is and how to prove who you are. This script asks Azure for that
  card and files it in your kubeconfig. It does not contain your password -
  on clusters with Microsoft Entra ID it tells kubectl to ask Azure for a
  short-lived token.

WHEN TO USE
  - You want to see the current AKS clusters.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-aks-credentials.sh [OPTIONS]
  Windows       get-aks-credentials.bat [OPTIONS]
  PowerShell    .\get-aks-credentials.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --resource-group VALUE
                        Azure resource group [default: profile
                        AZURE_RESOURCE_GROUP]
  --cluster VALUE       AKS cluster name [default: profile
                        AZURE_AKS_CLUSTER]
  --file VALUE          Write a separate kubeconfig file instead of changing
                        your own
  --context-name VALUE  Name for the kubectl context (default: the cluster
                        name)
  --overwrite           Replace an existing entry with the same name
  --admin               Fetch the local administrator certificate instead of
                        your own identity (often disabled)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./get-aks-credentials.sh --subscription Development --resource-group rg-demo --cluster aks-demo
    ./get-aks-credentials.sh --resource-group rg-demo --cluster aks-demo --file ./output/aks-demo.kubeconfig
    ./get-aks-credentials.sh --resource-group rg-demo --cluster aks-demo --overwrite --dry-run
  Windows
    get-aks-credentials.bat --subscription Development --resource-group rg-demo --cluster aks-demo
    get-aks-credentials.bat --resource-group rg-demo --cluster aks-demo --file .\output/aks-demo.kubeconfig
    get-aks-credentials.bat --resource-group rg-demo --cluster aks-demo --overwrite --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  az aks get-credentials --resource-group=<resource-group> --name=<cluster> --file=<file>
  [--context=<context-name>] [--overwrite-existing] [--admin] [--subscription=<subscription>]
  --only-show-errors
  az aks get-credentials --resource-group=<resource-group> --name=<cluster>
  [--context=<context-name>] [--overwrite-existing] [--admin] [--subscription=<subscription>]
  --only-show-errors

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  This is a context-changing script: without --file it switches your current
  kubectl context. A backup of your kubeconfig is made first
  (backups/kubeconfig-*).
  It asks for confirmation (or --yes). Use --file to leave your own
  kubeconfig untouched.
  Nothing in Azure is changed.

REQUIRED DEPENDENCIES
  az, kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): az, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Authentication failure (exit 10): the Azure CLI is not signed in.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-azure-login; then azure-login if the session expired.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  convert-aks-kubeconfig, switch-context, check-aks-connectivity,
  backup-kubeconfig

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
tk_arg file value '' 'path' 0 'Write a separate kubeconfig file instead of changing your own'
tk_arg context-name value '' 'ctx' 0 'Name for the kubectl context (default: the cluster name)'
tk_arg overwrite flag '' '' 0 'Replace an existing entry with the same name'
tk_arg admin flag '' '' 0 'Fetch the local administrator certificate instead of your own identity (often disabled)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg subscription value '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a
  tk_require resource-group cluster
  tk_explicit cluster
  if [ -n "${OPT_ADMIN}" ]; then
    tk_warn '--admin fetches a certificate with full cluster control that bypasses Microsoft Entra ID sign-in and Azure RBAC. Prefer your own identity.'
  fi
  if [ -n "${OPT_FILE}" ]; then
    tk_note "Writing a separate kubeconfig: ${OPT_FILE}. Your own kubeconfig is not changed."
    a=(az aks get-credentials "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}" "--file=${OPT_FILE}")
    [ -n "${OPT_CONTEXT_NAME}" ] && a+=("--context=${OPT_CONTEXT_NAME}")
    [ -n "${OPT_OVERWRITE}" ] && a+=(--overwrite-existing)
    [ -n "${OPT_ADMIN}" ] && a+=(--admin)
    [ -n "${OPT_SUBSCRIPTION}" ] && a+=("--subscription=${OPT_SUBSCRIPTION}")
    a+=(--only-show-errors)
    tk_run_cmd "${a[@]}"
    tk_note "Use it with: --kubeconfig ${OPT_FILE}"
  else
    tk_banner "Add AKS cluster '${OPT_CLUSTER}' to your kubeconfig and make it the CURRENT context"
    tk_confirm "This changes your kubeconfig and switches the current kubectl context to '${OPT_CLUSTER}'."
    if [ -n "${OPT_DRY_RUN}" ]; then
      tk_note "DRY RUN: would run: az aks get-credentials --resource-group ${OPT_RESOURCE_GROUP} --name ${OPT_CLUSTER}"
    else
      tk_backup_kubeconfig "$(tk_value 'ROOT')/backups/kubeconfig"
      a=(az aks get-credentials "--resource-group=${OPT_RESOURCE_GROUP}" "--name=${OPT_CLUSTER}")
      [ -n "${OPT_CONTEXT_NAME}" ] && a+=("--context=${OPT_CONTEXT_NAME}")
      [ -n "${OPT_OVERWRITE}" ] && a+=(--overwrite-existing)
      [ -n "${OPT_ADMIN}" ] && a+=(--admin)
      [ -n "${OPT_SUBSCRIPTION}" ] && a+=("--subscription=${OPT_SUBSCRIPTION}")
      a+=(--only-show-errors)
      tk_run_cmd "${a[@]}"
      tk_note 'Done. The current context is now the AKS cluster. Verify with get-current-context and check-cluster-access.'
      tk_note 'If kubectl asks you to sign in or reports '\''kubelogin'\'' missing, run convert-aks-kubeconfig.'
    fi
  fi
}

tk_run main
