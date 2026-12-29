# =============================================================================
# login-acr.ps1 - Sign Docker in to an Azure Container Registry with your Azure CLI identity.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\login-acr.ps1 --help   (or login-acr.bat /?)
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
  login-acr  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Sign Docker in to an Azure Container Registry with your Azure CLI
  identity.

SIMPLE EXPLANATION
  Azure Container Registry is like your company's private warehouse for
  sealed boxes (images). This script signs this computer in.

WHEN TO USE
  - Before pushing or pulling private images.

USAGE
  Linux/macOS   ./login-acr.sh [OPTIONS]
  Windows       login-acr.bat [OPTIONS]
  PowerShell    .\login-acr.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./login-acr.sh --registry myregistry
  Windows
    login-acr.bat --registry myregistry

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  az acr login --name=<registry> [--subscription=<subscription>] --only-show-errors

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Uses a short-lived token from your Azure sign-in; the registry admin
  password is never needed.
  Docker must be running. On a machine without Docker use build-acr-image
  (builds in Azure) instead.
  You need the AcrPush role to push and AcrPull to pull.

REQUIRED DEPENDENCIES
  az, docker

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): az, docker not found on PATH.
  - Authentication failure (exit 10): the Azure CLI is not signed in.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-azure-login; then azure-login if the session expired.

RELATED SCRIPTS
  push-acr-image, check-acr-access, azure-login, push-docker-image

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
Initialize-Tk @{ Name = 'login-acr'; Purpose = 'Sign Docker in to an Azure Container Registry with your Azure CLI identity.'; Deps = 'az docker' } $TkHelp
Add-TkArg 'registry' 'value' '@CFG:AZURE_CONTAINER_REGISTRY' 'azname' 0 'Azure Container Registry name'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('registry')
    $a = @('az', 'acr', 'login', "--name=$($Opt['registry'])")
    if ($Opt['subscription']) { $a += "--subscription=$($Opt['subscription'])" }
    $a += '--only-show-errors'
    Invoke-TkRunCmd $a
    Invoke-TkNote @("Docker is signed in to $($Opt['registry']).azurecr.io for about three hours. No password was typed or stored by this script.")
}

Start-Tk { Invoke-Main }
