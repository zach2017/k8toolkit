# =============================================================================
# push-acr-image.ps1 - Push a locally built image to an Azure Container Registry (signs Docker in first).
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : local (no cluster change)
# Help      : .\push-acr-image.ps1 --help   (or push-acr-image.bat /?)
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
  push-acr-image  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Push a locally built image to an Azure Container Registry (signs Docker in
  first).

SIMPLE EXPLANATION
  Azure Container Registry is like your company's private warehouse for
  sealed boxes (images). This script uploads the Azure container registries
  to a registry.

WHEN TO USE
  - The cluster must be able to pull the image.

USAGE
  Linux/macOS   ./push-acr-image.sh --image VALUE --tag VALUE [OPTIONS]
  Windows       push-acr-image.bat --image VALUE --tag VALUE [OPTIONS]
  PowerShell    .\push-acr-image.ps1 --image VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Container image, without the tag
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --registry VALUE      Azure Container Registry name [default: profile
                        AZURE_CONTAINER_REGISTRY]
  --dry-run             Preview the change without applying it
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
    ./push-acr-image.sh --registry myregistry --image java-api-server --tag 1.0.0
    ./push-acr-image.sh --registry myregistry --image java-api-server --tag 1.0.0 --dry-run
  Windows
    push-acr-image.bat --registry myregistry --image java-api-server --tag 1.0.0
    push-acr-image.bat --registry myregistry --image java-api-server --tag 1.0.0 --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  az acr login --name=<registry> [--subscription=<subscription>] --only-show-errors
  docker tag <image>:<tag> <registry>.azurecr.io/<image>:<tag>
  docker push <registry>.azurecr.io/<image>:<tag>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The local image NAME:TAG must exist (build-docker-image or
  build-java-docker-image).
  Build for the architecture of the AKS nodes (usually linux/amd64).
  Stored images use registry storage, which is billed.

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  login-acr, build-acr-image, list-acr-tags, check-aks-acr-integration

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
Initialize-Tk @{ Name = 'push-acr-image'; Purpose = 'Push a locally built image to an Azure Container Registry (signs Docker in first).'; Deps = 'az docker' } $TkHelp
Add-TkArg 'registry' 'value' '@CFG:AZURE_CONTAINER_REGISTRY' 'azname' 0 'Azure Container Registry name'
Add-TkArg 'image' 'value' '' 'image' 1 'Container image, without the tag'
Add-TkArg 'tag' 'value' '' 'name' 1 'Container image tag (never ''latest'' for real deployments)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('registry')
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkFail @('2', 'Refusing to push the tag ''latest''. Push a fixed version tag.')
    }
    if ($Opt['dry-run']) {
        Invoke-TkNote @("DRY RUN: would run: az acr login --name $($Opt['registry'])")
        Invoke-TkNote @("DRY RUN: would run: docker tag $($Opt['image']):$($Opt['tag']) $($Opt['registry']).azurecr.io/$($Opt['image']):$($Opt['tag'])")
        Invoke-TkNote @("DRY RUN: would run: docker push $($Opt['registry']).azurecr.io/$($Opt['image']):$($Opt['tag'])")
    } else {
        $a = @('az', 'acr', 'login', "--name=$($Opt['registry'])")
        if ($Opt['subscription']) { $a += "--subscription=$($Opt['subscription'])" }
        $a += '--only-show-errors'
        Invoke-TkRunCmd $a
        Invoke-TkRunCmd @('docker', 'tag', "$($Opt['image']):$($Opt['tag'])", "$($Opt['registry']).azurecr.io/$($Opt['image']):$($Opt['tag'])")
        Invoke-TkRunCmd @('docker', 'push', "$($Opt['registry']).azurecr.io/$($Opt['image']):$($Opt['tag'])")
        Invoke-TkNote @("Pushed $($Opt['registry']).azurecr.io/$($Opt['image']):$($Opt['tag']).")
    }
}

Start-Tk { Invoke-Main }
