# =============================================================================
# check-aks-azure-rbac.ps1 - Show how an AKS cluster signs users in and authorizes them (Entra ID, Azure RBAC, Kubernetes RBAC, local accounts).
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\check-aks-azure-rbac.ps1 --help   (or check-aks-azure-rbac.bat /?)
#
# Generated from registry/19-azure-aks.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib\powershell) and run tools/generate.py again.
# =============================================================================
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', '..', 'lib', 'powershell', 'Tk.ps1'))

$TkHelp = @'
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-aks-azure-rbac  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Show how an AKS cluster signs users in and authorizes them (Entra ID,
  Azure RBAC, Kubernetes RBAC, local accounts).

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script inspects the AKS clusters and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-aks-azure-rbac.sh [OPTIONS]
  Windows       check-aks-azure-rbac.bat [OPTIONS]
  PowerShell    .\check-aks-azure-rbac.ps1 [OPTIONS]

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
    ./check-aks-azure-rbac.sh --resource-group rg-demo --cluster aks-demo
    ./check-aks-azure-rbac.sh --resource-group rg-demo --cluster aks-demo --output json
  Windows
    check-aks-azure-rbac.bat --resource-group rg-demo --cluster aks-demo
    check-aks-azure-rbac.bat --resource-group rg-demo --cluster aks-demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az aks show --resource-group=<resource-group> --name=<cluster> --query enableRbac -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query aadProfile.managed -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query aadProfile.enableAzureRbac
  -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query
  aadProfile.adminGroupObjectIDs -o tsv
  az aks show --resource-group=<resource-group> --name=<cluster> --query disableLocalAccounts -o tsv

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Role assignments are not listed or changed here.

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
  check-current-user, convert-aks-kubeconfig, get-role-bindings,
  check-user-permission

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
'@
Initialize-Tk @{ Name = 'check-aks-azure-rbac'; Purpose = 'Show how an AKS cluster signs users in and authorizes them (Entra ID, Azure RBAC, Kubernetes RBAC, local accounts).'; Deps = 'az' } $TkHelp
Add-TkArg 'resource-group' 'value' '@CFG:AZURE_RESOURCE_GROUP' 'azname' 0 'Azure resource group'
Add-TkArg 'cluster' 'value' '@CFG:AZURE_AKS_CLUSTER' 'azname' 0 'AKS cluster name'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('resource-group', 'cluster')
    Invoke-TkLreport @('AKS authentication and authorization')
    Invoke-TkField @('Cluster', "$($Opt['resource-group'])/$($Opt['cluster'])")
    Invoke-TkShow @('Kubernetes RBAC enabled', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'enableRbac', '-o', 'tsv')
    Invoke-TkShow @('Microsoft Entra ID integration (managed)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'aadProfile.managed', '-o', 'tsv')
    Invoke-TkShow @('Azure RBAC for Kubernetes authorization', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'aadProfile.enableAzureRbac', '-o', 'tsv')
    Invoke-TkShow @('Cluster admin groups (object IDs)', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'aadProfile.adminGroupObjectIDs', '-o', 'tsv')
    Invoke-TkShow @('Local accounts disabled', 'az', 'aks', 'show', "--resource-group=$($Opt['resource-group'])", "--name=$($Opt['cluster'])", '--query', 'disableLocalAccounts', '-o', 'tsv')
    Invoke-TkSection @('How the pieces fit')
    Invoke-TkInfoline @('Authentication (who are you): Microsoft Entra ID through kubelogin, or a local client certificate when local accounts are allowed.')
    Invoke-TkInfoline @('Authorization (what may you do): Kubernetes RBAC (Roles and RoleBindings inside the cluster) and, when enabled, Azure RBAC (role assignments in Azure such as ''Azure Kubernetes Service RBAC Reader''). Access is granted when EITHER allows it.')
    Invoke-TkInfoline @('With Entra ID, the user and group names in RoleBindings are object IDs, not display names.')
    Invoke-TkInfoline @('None of this controls the demo applications. Their users and roles live in Keycloak.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
