# =============================================================================
# pull-docker-image.ps1 - Download an image with a fixed tag or digest from its registry.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\pull-docker-image.ps1 --help   (or pull-docker-image.bat /?)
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
  pull-docker-image  (version 1.0.0, category 17-docker)

PURPOSE
  Download an image with a fixed tag or digest from its registry.

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script downloads the container images from a registry.

WHEN TO USE
  - You need the image locally.

USAGE
  Linux/macOS   ./pull-docker-image.sh --image VALUE [OPTIONS]
  Windows       pull-docker-image.bat --image VALUE [OPTIONS]
  PowerShell    .\pull-docker-image.ps1 --image VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --image VALUE         Image reference, as NAME:TAG or NAME@sha256:DIGEST

OPTIONAL ARGUMENTS
  --target-platform VALUE
                        Platform to pull, for example linux/amd64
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
    ./pull-docker-image.sh --image curlimages/curl:8.24.0
    ./pull-docker-image.sh --image eclipse-temurin:25.0.5.1_2-jre-noble --target-platform linux/amd64 --dry-run
  Windows
    pull-docker-image.bat --image curlimages/curl:8.24.0
    pull-docker-image.bat --image eclipse-temurin:25.0.5.1_2-jre-noble --target-platform linux/amd64 --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker pull [--platform=<target-platform>] <image>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Use a fixed tag (or a digest). The tag 'latest' is refused or warned
  about: it does not tell you what you are running and breaks rollbacks.
  Sign in to a private registry first: 'docker login REGISTRY' (it prompts
  for the password), or for Azure Container Registry 'az acr login --name
  NAME'. Never pass a password on the command line.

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
  save-docker-image, load-image-into-kind, download-required-images,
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
Initialize-Tk @{ Name = 'pull-docker-image'; Purpose = 'Download an image with a fixed tag or digest from its registry.'; Deps = 'docker' } $TkHelp
Add-TkArg 'image' 'value' '' 'image' 1 'Image reference, as NAME:TAG or NAME@sha256:DIGEST'
Add-TkArg 'target-platform' 'value' '' 'str' 0 'Platform to pull, for example linux/amd64'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('fn', 'tk_image_pinned', "$($Opt['image'])"))) {
        Invoke-TkFail @('2', "'$($Opt['image'])' has no fixed tag or digest. Give NAME:TAG (not 'latest') or NAME@sha256:DIGEST.")
    }
    $a = @('docker', 'pull')
    if ($Opt['target-platform']) { $a += "--platform=$($Opt['target-platform'])" }
    $a += "$($Opt['image'])"
    Invoke-TkExec $a
}

Start-Tk { Invoke-Main }
