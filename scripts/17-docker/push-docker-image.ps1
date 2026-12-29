# =============================================================================
# push-docker-image.ps1 - Upload a local image to its registry.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\push-docker-image.ps1 --help   (or push-docker-image.bat /?)
#
# Generated from registry/17-docker.yaml by tools/generate.py.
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
  push-docker-image  (version 1.0.0, category 17-docker)

PURPOSE
  Upload a local image to its registry.

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script uploads the container images to a registry.

WHEN TO USE
  - The cluster must be able to pull the image.

USAGE
  Linux/macOS   ./push-docker-image.sh --image VALUE --tag VALUE [OPTIONS]
  Windows       push-docker-image.bat --image VALUE --tag VALUE [OPTIONS]
  PowerShell    .\push-docker-image.ps1 --image VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Container image, without the tag
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --dry-run             Preview the change without applying it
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
    ./push-docker-image.sh --image localhost:5001/java-api-server --tag 1.0.0
    ./push-docker-image.sh --image myregistry.azurecr.io/java-api-server --tag 1.0.0 --dry-run
  Windows
    push-docker-image.bat --image localhost:5001/java-api-server --tag 1.0.0
    push-docker-image.bat --image myregistry.azurecr.io/java-api-server --tag 1.0.0 --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker push <image>:<tag>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Sign in to a private registry first: 'docker login REGISTRY' (it prompts
  for the password), or for Azure Container Registry 'az acr login --name
  NAME'. Never pass a password on the command line.
  The image name must start with the registry host (for example
  localhost:5001/ or myregistry.azurecr.io/). Without one Docker pushes to
  Docker Hub.
  'unauthorized' or 'denied' means you are not signed in or lack push
  rights.

REQUIRED DEPENDENCIES
  docker

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  tag-docker-image, push-java-docker-image, check-registry-access,
  get-image-digest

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
  docs/07-Kind-Guide.md
  https://docs.docker.com/reference/cli/docker/
  https://docs.docker.com/build/building/multi-platform/
  https://docs.docker.com/build/building/best-practices/
============================================================
'@
Initialize-Tk @{ Name = 'push-docker-image'; Purpose = 'Upload a local image to its registry.'; Deps = 'docker' } $TkHelp
Add-TkArg 'image' 'value' '' 'image' 1 'Container image, without the tag'
Add-TkArg 'tag' 'value' '' 'name' 1 'Container image tag (never ''latest'' for real deployments)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkFail @('2', 'Refusing to push the tag ''latest''. Push a fixed version tag.')
    }
    Invoke-TkExec @('docker', 'push', "$($Opt['image']):$($Opt['tag'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Pushed $($Opt['image']):$($Opt['tag']). Record the digest with get-image-digest for exact, repeatable deployments.")
    }
}

Start-Tk { Invoke-Main }
