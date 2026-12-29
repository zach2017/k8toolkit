# =============================================================================
# check-acr-access.ps1 - Check that an Azure Container Registry exists, is healthy and that you can read from it.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\check-acr-access.ps1 --help   (or check-acr-access.bat /?)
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
  check-acr-access  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Check that an Azure Container Registry exists, is healthy and that you can
  read from it.

SIMPLE EXPLANATION
  Azure Container Registry is like your company's private warehouse for
  sealed boxes (images). This script inspects the Azure container registries
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-acr-access.sh [OPTIONS]
  Windows       check-acr-access.bat [OPTIONS]
  PowerShell    .\check-acr-access.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --registry VALUE      Azure Container Registry name [default: profile
                        AZURE_CONTAINER_REGISTRY]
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
    ./check-acr-access.sh --registry myregistry
    ./check-acr-access.sh --registry myregistry --output json
  Windows
    check-acr-access.bat --registry myregistry
    check-acr-access.bat --registry myregistry --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  az account show --query name -o tsv
  az acr show --name=<registry> --query loginServer -o tsv
  az acr show --name=<registry> --query publicNetworkAccess -o tsv
  az acr repository list --name=<registry> --top=1 -o tsv
  az acr show --name=<registry> --query adminUserEnabled -o tsv

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Whether the CLUSTER can pull from the registry is a different question:
  see check-aks-acr-integration.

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
  check-aks-acr-integration, login-acr, list-acr-repositories,
  check-registry-access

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
Initialize-Tk @{ Name = 'check-acr-access'; Purpose = 'Check that an Azure Container Registry exists, is healthy and that you can read from it.'; Deps = 'az' } $TkHelp
Add-TkArg 'registry' 'value' '@CFG:AZURE_CONTAINER_REGISTRY' 'azname' 0 'Azure Container Registry name'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('registry')
    Invoke-TkLreport @('Azure Container Registry access check')
    Invoke-TkField @('Registry', "$($Opt['registry'])")
    Invoke-TkCheck @('The Azure CLI is signed in', 'ok', '', '10', 'No valid Azure session. Run azure-login.', 'azure-login', 'az', 'account', 'show', '--query', 'name', '-o', 'tsv')
    Invoke-TkCheck @('The registry exists and you may see it', 'ok', '', '6', 'The registry was not found in this subscription, or you have no Reader access.', 'list-acr-registries', 'az', 'acr', 'show', "--name=$($Opt['registry'])", '--query', 'loginServer', '-o', 'tsv')
    Invoke-TkShow @('Login server', 'az', 'acr', 'show', "--name=$($Opt['registry'])", '--query', 'loginServer', '-o', 'tsv')
    Invoke-TkShow @('Public network access', 'az', 'acr', 'show', "--name=$($Opt['registry'])", '--query', 'publicNetworkAccess', '-o', 'tsv')
    Invoke-TkCheck @('You can list repositories (pull access)', 'ok', '', '5', 'Listing repositories failed. You need the AcrPull role (or Reader plus AcrPull), and network access when the registry is private.', 'check-aks-acr-integration get-acr-info', 'az', 'acr', 'repository', 'list', "--name=$($Opt['registry'])", '--top=1', '-o', 'tsv')
    Invoke-TkWcheck @('The registry admin user is disabled', 'eq', 'false', '8', 'A shared admin user name and password are enabled. Identities (AcrPull, AcrPush) are safer.', 'get-acr-info', 'az', 'acr', 'show', "--name=$($Opt['registry'])", '--query', 'adminUserEnabled', '-o', 'tsv')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
