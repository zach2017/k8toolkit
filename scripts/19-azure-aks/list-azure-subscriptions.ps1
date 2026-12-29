# =============================================================================
# list-azure-subscriptions.ps1 - List the Azure subscriptions your account can use and which one is active.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\list-azure-subscriptions.ps1 --help   (or list-azure-subscriptions.bat /?)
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
  list-azure-subscriptions  (version 1.0.0, category 19-azure-aks)

PURPOSE
  List the Azure subscriptions your account can use and which one is active.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script lists the AKS clusters that exist right now.

WHEN TO USE
  - You want an overview of the AKS clusters.
  - You need a name to pass to another script.

USAGE
  Linux/macOS   ./list-azure-subscriptions.sh [OPTIONS]
  Windows       list-azure-subscriptions.bat [OPTIONS]
  PowerShell    .\list-azure-subscriptions.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --subscription VALUE  Azure subscription name or ID [default: profile
                        AZURE_SUBSCRIPTION_ID]
  --output VALUE        Output format: table, json, yaml, csv (default:
                        profile value, else table)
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
    ./list-azure-subscriptions.sh
    ./list-azure-subscriptions.sh --output json
  Windows
    list-azure-subscriptions.bat
    list-azure-subscriptions.bat --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  az account list --query
  [].{name:name,subscriptionId:id,state:state,active:isDefault,tenantId:tenantId}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Every script accepts --subscription to work in another subscription
  without changing the active one.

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
  set-azure-subscription, get-azure-account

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
Initialize-Tk @{ Name = 'list-azure-subscriptions'; Purpose = 'List the Azure subscriptions your account can use and which one is active.'; Deps = 'az' } $TkHelp
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,yaml,csv' 0 'Output format: table, json, yaml, csv (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkAz @('account', 'list', '--query', '[].{name:name,subscriptionId:id,state:state,active:isDefault,tenantId:tenantId}')
}

Start-Tk { Invoke-Main }
