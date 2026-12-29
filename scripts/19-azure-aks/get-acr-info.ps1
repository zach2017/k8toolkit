# =============================================================================
# get-acr-info.ps1 - Show the main settings of one Azure Container Registry.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\get-acr-info.ps1 --help   (or get-acr-info.bat /?)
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
  get-acr-info  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Show the main settings of one Azure Container Registry.

SIMPLE EXPLANATION
  Azure Container Registry is like your company's private warehouse for
  sealed boxes (images). This script reads the current Azure container
  registries and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current Azure container registries.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-acr-info.sh [OPTIONS]
  Windows       get-acr-info.bat [OPTIONS]
  PowerShell    .\get-acr-info.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --registry VALUE      Azure Container Registry name [default: profile
                        AZURE_CONTAINER_REGISTRY]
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
    ./get-acr-info.sh --registry myregistry
    ./get-acr-info.sh --registry myregistry --output json
  Windows
    get-acr-info.bat --registry myregistry
    get-acr-info.bat --registry myregistry --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  az acr show --name=<registry> --query
  {name:name,loginServer:loginServer,sku:sku.name,resourceGroup:resourceGroup,location:location,adminUser:adminUserEnabled,publicAccess:publicNetworkAccess,anonymousPull:anonymousPullEnabled,zoneRedundancy:zoneRedundancy,state:provisioningState}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Images are addressed as LOGINSERVER/NAME:TAG, for example
  myregistry.azurecr.io/java-api-server:1.0.0.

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
  list-acr-registries, list-acr-repositories, check-acr-access, login-acr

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
Initialize-Tk @{ Name = 'get-acr-info'; Purpose = 'Show the main settings of one Azure Container Registry.'; Deps = 'az' } $TkHelp
Add-TkArg 'registry' 'value' '@CFG:AZURE_CONTAINER_REGISTRY' 'azname' 0 'Azure Container Registry name'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,yaml,csv' 0 'Output format: table, json, yaml, csv (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('registry')
    Invoke-TkAz @('acr', 'show', "--name=$($Opt['registry'])", '--query', '{name:name,loginServer:loginServer,sku:sku.name,resourceGroup:resourceGroup,location:location,adminUser:adminUserEnabled,publicAccess:publicNetworkAccess,anonymousPull:anonymousPullEnabled,zoneRedundancy:zoneRedundancy,state:provisioningState}')
}

Start-Tk { Invoke-Main }
