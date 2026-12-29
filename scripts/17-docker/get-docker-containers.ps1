# =============================================================================
# get-docker-containers.ps1 - List Docker containers with image, status and published ports.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\get-docker-containers.ps1 --help   (or get-docker-containers.bat /?)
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
  get-docker-containers  (version 1.0.0, category 17-docker)

PURPOSE
  List Docker containers with image, status and published ports.

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script reads the current container images and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current container images.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-docker-containers.sh [OPTIONS]
  Windows       get-docker-containers.bat [OPTIONS]
  PowerShell    .\get-docker-containers.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --all                 Include stopped containers
  --filter VALUE        Docker filter, for example name=kind or
                        label=io.x-k8s.kind.cluster=demo-cluster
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
    ./get-docker-containers.sh
    ./get-docker-containers.sh --all
    ./get-docker-containers.sh --filter name=kind
  Windows
    get-docker-containers.bat
    get-docker-containers.bat --all
    get-docker-containers.bat --filter name=kind

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker ps [--all] --format {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}} [--filter=<filter>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Kind nodes show up here as containers named CLUSTER-control-plane and
  CLUSTER-worker.
  PORTS shows what is published on your computer, for example
  127.0.0.1:5001->5000/tcp.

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
  get-kind-nodes, check-kind-port-mappings, get-docker-networks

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
Initialize-Tk @{ Name = 'get-docker-containers'; Purpose = 'List Docker containers with image, status and published ports.'; Deps = 'docker' } $TkHelp
Add-TkArg 'all' 'flag' '' '' 0 'Include stopped containers'
Add-TkArg 'filter' 'value' '' 'str' 0 'Docker filter, for example name=kind or label=io.x-k8s.kind.cluster=demo-cluster'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('NAME,IMAGE,STATUS,PORTS', 'x', 'docker', 'ps')
    if ($Opt['all']) { $a += '--all' }
    $a += '--format'
    $a += '{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
    if ($Opt['filter']) { $a += "--filter=$($Opt['filter'])" }
    Invoke-TkTable $a
}

Start-Tk { Invoke-Main }
