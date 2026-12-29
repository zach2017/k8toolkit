# =============================================================================
# tag-docker-image.ps1 - Give an existing local image an additional name (for example the name of your registry).
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\tag-docker-image.ps1 --help   (or tag-docker-image.bat /?)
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
  tag-docker-image  (version 1.0.0, category 17-docker)

PURPOSE
  Give an existing local image an additional name (for example the name of
  your registry).

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script gives an image an additional name.

WHEN TO USE
  - An image must be pushed to another registry.

USAGE
  Linux/macOS   ./tag-docker-image.sh --source VALUE --target VALUE [OPTIONS]
  Windows       tag-docker-image.bat --source VALUE --target VALUE [OPTIONS]
  PowerShell    .\tag-docker-image.ps1 --source VALUE --target VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --source VALUE        Existing image, as NAME:TAG
  --target VALUE        New name, as REGISTRY/NAME:TAG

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
    ./tag-docker-image.sh --source java-api-server:1.0.0 --target localhost:5001/java-api-server:1.0.0
    ./tag-docker-image.sh --source java-api-server:1.0.0 --target myregistry.azurecr.io/java-api-server:1.0.0 --dry-run
  Windows
    tag-docker-image.bat --source java-api-server:1.0.0 --target localhost:5001/java-api-server:1.0.0
    tag-docker-image.bat --source java-api-server:1.0.0 --target myregistry.azurecr.io/java-api-server:1.0.0 --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker tag <source> <target>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Tagging copies nothing; it adds a second label to the same image. The
  registry part of the name decides where 'docker push' sends it.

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
  push-docker-image, build-docker-image, get-docker-images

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
Initialize-Tk @{ Name = 'tag-docker-image'; Purpose = 'Give an existing local image an additional name (for example the name of your registry).'; Deps = 'docker' } $TkHelp
Add-TkArg 'source' 'value' '' 'image' 1 'Existing image, as NAME:TAG'
Add-TkArg 'target' 'value' '' 'image' 1 'New name, as REGISTRY/NAME:TAG'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('fn', 'tk_image_pinned', "$($Opt['target'])"))) {
        Invoke-TkFail @('2', "The target '$($Opt['target'])' has no fixed tag. Use NAME:TAG with a real version, not 'latest'.")
    }
    Invoke-TkExec @('docker', 'tag', "$($Opt['source'])", "$($Opt['target'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Tagged $($Opt['source']) as $($Opt['target']).")
    }
}

Start-Tk { Invoke-Main }
