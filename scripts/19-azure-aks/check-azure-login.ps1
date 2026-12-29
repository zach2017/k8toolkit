# =============================================================================
# check-azure-login.ps1 - Check whether the Azure CLI is signed in and which subscription is active.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\check-azure-login.ps1 --help   (or check-azure-login.bat /?)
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
  check-azure-login  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Check whether the Azure CLI is signed in and which subscription is active.

SIMPLE EXPLANATION
  AKS is like renting a fully managed store building from Microsoft: they
  run the manager's office (control plane), you run the departments. This
  script inspects the AKS clusters and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-azure-login.sh [OPTIONS]
  Windows       check-azure-login.bat [OPTIONS]
  PowerShell    .\check-azure-login.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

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
    ./check-azure-login.sh
    ./check-azure-login.sh --output json
  Windows
    check-azure-login.bat
    check-azure-login.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az account show --query name -o tsv
  az account show --query user.name -o tsv
  az account show --query id -o tsv
  az account show --query tenantId -o tsv
  az account show --query environmentName -o tsv

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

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
  azure-login, get-azure-account, list-azure-subscriptions, check-kubelogin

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
Initialize-Tk @{ Name = 'check-azure-login'; Purpose = 'Check whether the Azure CLI is signed in and which subscription is active.'; Deps = 'az' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Azure sign-in check')
    Invoke-TkCheck @('The Azure CLI is installed', 'ok', '', '3', 'The az command was not found on PATH.', 'install-local-tool check-azure-cli', 'fn', 'tk_tool_version', 'az')
    Invoke-TkCheck @('The Azure CLI is signed in', 'ok', '', '10', 'No valid Azure session. Run azure-login.', 'azure-login', 'az', 'account', 'show', '--query', 'name', '-o', 'tsv')
    Invoke-TkShow @('Signed-in user', 'az', 'account', 'show', '--query', 'user.name', '-o', 'tsv')
    Invoke-TkShow @('Active subscription', 'az', 'account', 'show', '--query', 'name', '-o', 'tsv')
    Invoke-TkShow @('Subscription ID', 'az', 'account', 'show', '--query', 'id', '-o', 'tsv')
    Invoke-TkShow @('Tenant ID', 'az', 'account', 'show', '--query', 'tenantId', '-o', 'tsv')
    Invoke-TkShow @('Cloud', 'az', 'account', 'show', '--query', 'environmentName', '-o', 'tsv')
    Invoke-TkWcheck @('kubelogin is installed (needed for clusters with Microsoft Entra ID sign-in)', 'ok', '', '3', 'kubelogin was not found. Without it kubectl cannot sign in to Entra-integrated AKS clusters.', 'check-kubelogin install-local-tool', 'fn', 'tk_tool_version', 'kubelogin')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
