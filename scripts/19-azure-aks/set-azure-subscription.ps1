# =============================================================================
# set-azure-subscription.ps1 - Make another subscription the active one for the Azure CLI on this computer.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\set-azure-subscription.ps1 --help   (or set-azure-subscription.bat /?)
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
  set-azure-subscription  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Make another subscription the active one for the Azure CLI on this
  computer.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script sets a value on the AKS clusters.

WHEN TO USE
  - A limit or default must be defined.

USAGE
  Linux/macOS   ./set-azure-subscription.sh --subscription VALUE [OPTIONS]
  Windows       set-azure-subscription.bat --subscription VALUE [OPTIONS]
  PowerShell    .\set-azure-subscription.ps1 --subscription VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --subscription VALUE  Subscription name or ID [default: profile
                        AZURE_SUBSCRIPTION_ID]

OPTIONAL ARGUMENTS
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
    ./set-azure-subscription.sh --subscription Development
  Windows
    set-azure-subscription.bat --subscription Development

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  az account set --subscription <subscription>
  az account show --query name -o tsv

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This changes which subscription later az commands use by default on this
  computer. Nothing in Azure is changed.
  You do not have to switch: pass --subscription to an individual script
  instead.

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
  list-azure-subscriptions, get-azure-account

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
Initialize-Tk @{ Name = 'set-azure-subscription'; Purpose = 'Make another subscription the active one for the Azure CLI on this computer.'; Deps = 'az' } $TkHelp
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 1 'Subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkExplicit @('subscription')
    Invoke-TkRunCmd @('az', 'account', 'set', '--subscription', "$($Opt['subscription'])")
    Invoke-TkNote @('Active subscription is now:')
    Invoke-TkRunCmd @('az', 'account', 'show', '--query', 'name', '-o', 'tsv')
}

Start-Tk { Invoke-Main }
