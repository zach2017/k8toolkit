# =============================================================================
# get-docker-images.ps1 - List the container images stored on this computer.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\get-docker-images.ps1 --help   (or get-docker-images.bat /?)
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
  get-docker-images  (version 1.0.0, category 17-docker)

PURPOSE
  List the container images stored on this computer.

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script reads the current container images and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current container images.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-docker-images.sh [OPTIONS]
  Windows       get-docker-images.bat [OPTIONS]
  PowerShell    .\get-docker-images.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --filter VALUE        Only images whose name matches, for example
                        'registry.example.com/*' or 'java-*'
  --output VALUE        Output format: table, json, csv, yaml, markdown,
                        html, text (default: profile value, else table)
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
    ./get-docker-images.sh
    ./get-docker-images.sh --filter 'localhost:5001/*'
    ./get-docker-images.sh --output json
  Windows
    get-docker-images.bat
    get-docker-images.bat --filter 'localhost:5001/*'
    get-docker-images.bat --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker images --format {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}\t{{.CreatedSince}}
  [--filter=reference=<filter>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  These are the images on YOUR computer. A Kind cluster has its own image
  store inside each node: see load-image-into-kind.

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

RELATED SCRIPTS
  inspect-docker-image, get-image-digest, load-image-into-kind,
  get-docker-disk-usage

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
Initialize-Tk @{ Name = 'get-docker-images'; Purpose = 'List the container images stored on this computer.'; Deps = 'docker' } $TkHelp
Add-TkArg 'filter' 'value' '' 'str' 0 'Only images whose name matches, for example ''registry.example.com/*'' or ''java-*'''
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('REPOSITORY,TAG,IMAGE-ID,SIZE,CREATED', 'x', 'docker', 'images', '--format', '{{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}\t{{.CreatedSince}}')
    if ($Opt['filter']) { $a += "--filter=reference=$($Opt['filter'])" }
    Invoke-TkTable $a
}

Start-Tk { Invoke-Main }
