# =============================================================================
# build-acr-image.ps1 - Build a container image inside Azure Container Registry (no local Docker needed) and store it there.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : CHANGE (modifies resources)
# Help      : .\build-acr-image.ps1 --help   (or build-acr-image.bat /?)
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
  build-acr-image  (version 1.0.0, category 19-azure-aks)

PURPOSE
  Build a container image inside Azure Container Registry (no local Docker
  needed) and store it there.

SIMPLE EXPLANATION
  Azure Container Registry is like your company's private warehouse for
  sealed boxes (images). This script builds the Azure container registries
  on this computer.

WHEN TO USE
  - The source code changed.

USAGE
  Linux/macOS   ./build-acr-image.sh --image VALUE --tag VALUE [OPTIONS]
  Windows       build-acr-image.bat --image VALUE --tag VALUE [OPTIONS]
  PowerShell    .\build-acr-image.ps1 --image VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Container image, without the tag
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --registry VALUE      Azure Container Registry name [default: profile
                        AZURE_CONTAINER_REGISTRY]
  --file VALUE          Dockerfile, relative to the context folder [default:
                        Dockerfile]
  --context VALUE       Build context folder to upload [default: .]
  --target-platform VALUE
                        Target platform, for example linux/amd64
  --build-arg VALUE     Build argument, KEY=VALUE (repeatable; never for
                        secrets)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./build-acr-image.sh --registry myregistry --image grocery-api --tag 1.0.0 --file Dockerfile
    ./build-acr-image.sh --registry myregistry --image java-api-server --tag 1.0.0 --context ./applications/java-api-server --dry-run
  Windows
    build-acr-image.bat --registry myregistry --image grocery-api --tag 1.0.0 --file Dockerfile
    build-acr-image.bat --registry myregistry --image java-api-server --tag 1.0.0 --context .\applications/java-api-server --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  az acr build --registry=<registry> --image=<image>:<tag> --file=<file>
  [--platform=<target-platform>] [--build-arg=<_>] [--subscription=<subscription>]
  --only-show-errors <context>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  This operation can create Azure charges (build minutes and storage). It
  asks for confirmation, or needs --yes.
  You need the Contributor or AcrPush role plus permission to run tasks on
  the registry.
  Build arguments are stored in the image history; never pass secrets with
  --build-arg.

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
  - Resource missing (exit 6): no resource with that name in the namespace.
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
  push-acr-image, build-docker-image, list-acr-tags, build-java-docker-image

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
Initialize-Tk @{ Name = 'build-acr-image'; Purpose = 'Build a container image inside Azure Container Registry (no local Docker needed) and store it there.'; Deps = 'az kubectl' } $TkHelp
Add-TkArg 'registry' 'value' '@CFG:AZURE_CONTAINER_REGISTRY' 'azname' 0 'Azure Container Registry name'
Add-TkArg 'image' 'value' '' 'image' 1 'Container image, without the tag'
Add-TkArg 'tag' 'value' '' 'name' 1 'Container image tag (never ''latest'' for real deployments)'
Add-TkArg 'file' 'value' 'Dockerfile' 'str' 0 'Dockerfile, relative to the context folder'
Add-TkArg 'context' 'value' '.' 'dir' 0 'Build context folder to upload'
Add-TkArg 'target-platform' 'value' '' 'str' 0 'Target platform, for example linux/amd64'
Add-TkArg 'build-arg' 'multi' '' 'kv' 0 'Build argument, KEY=VALUE (repeatable; never for secrets)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('registry')
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkFail @('2', 'The tag ''latest'' is not a version. Give a fixed tag such as 1.0.0.')
    }
    Invoke-TkBanner @("Build $($Opt['image']):$($Opt['tag']) in Azure Container Registry '$($Opt['registry'])' (ACR Tasks)")
    Invoke-TkNote @('COST NOTICE: ACR Tasks bills build time per second, and the image uses registry storage.')
    Invoke-TkNote @("The context folder '$($Opt['context'])' is uploaded to Azure. Check that it contains no secrets (.dockerignore).")
    Invoke-TkConfirm @("Upload '$($Opt['context'])' and run a billable build in registry '$($Opt['registry'])'?")
    if ($Opt['dry-run']) {
        Invoke-TkNote @("DRY RUN: would run: az acr build --registry $($Opt['registry']) --image $($Opt['image']):$($Opt['tag']) --file $($Opt['file']) $($Opt['context'])")
    } else {
        $a = @('az', 'acr', 'build', "--registry=$($Opt['registry'])", "--image=$($Opt['image']):$($Opt['tag'])", "--file=$($Opt['file'])")
        if ($Opt['target-platform']) { $a += "--platform=$($Opt['target-platform'])" }
        foreach ($i in (Get-TkItems $Opt['build-arg'])) { $a += "--build-arg=$($i)" }
        if ($Opt['subscription']) { $a += "--subscription=$($Opt['subscription'])" }
        $a += '--only-show-errors'
        $a += "$($Opt['context'])"
        Invoke-TkRunCmd $a
        Invoke-TkNote @("Built and stored $($Opt['registry']).azurecr.io/$($Opt['image']):$($Opt['tag']).")
    }
}

Start-Tk { Invoke-Main }
