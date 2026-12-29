# =============================================================================
# load-docker-image.ps1 - Read images from a tar archive into the local Docker image list.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\load-docker-image.ps1 --help   (or load-docker-image.bat /?)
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
  load-docker-image  (version 1.0.0, category 17-docker)

PURPOSE
  Read images from a tar archive into the local Docker image list.

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script copies the container images into the place where the
  cluster can use them.

WHEN TO USE
  - A locally built image must run in a local cluster.

USAGE
  Linux/macOS   ./load-docker-image.sh --archive VALUE [OPTIONS]
  Windows       load-docker-image.bat --archive VALUE [OPTIONS]
  PowerShell    .\load-docker-image.ps1 --archive VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --archive VALUE       Archive file created with save-docker-image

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
    ./load-docker-image.sh --archive ./output/images.tar
    ./load-docker-image.sh --archive ./output/images.tar --dry-run
  Windows
    load-docker-image.bat --archive .\output/images.tar
    load-docker-image.bat --archive .\output/images.tar --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker load --input=<archive>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Only load archives from a source you trust; verify the checksum first
  (validate-offline-bundle).
  This fills the image list of Docker on this computer. A Kind cluster needs
  load-image-archive-into-kind.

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
  save-docker-image, load-image-archive-into-kind, validate-offline-bundle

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
Initialize-Tk @{ Name = 'load-docker-image'; Purpose = 'Read images from a tar archive into the local Docker image list.'; Deps = 'docker' } $TkHelp
Add-TkArg 'archive' 'value' '' 'file' 1 'Archive file created with save-docker-image'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkExec @('docker', 'load', "--input=$($Opt['archive'])")
}

Start-Tk { Invoke-Main }
