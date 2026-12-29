# =============================================================================
# get-docker-networks.ps1 - List Docker networks, or show which containers are attached to one network.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\get-docker-networks.ps1 --help   (or get-docker-networks.bat /?)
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
  get-docker-networks  (version 1.0.0, category 17-docker)

PURPOSE
  List Docker networks, or show which containers are attached to one
  network.

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script reads the current container images and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current container images.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-docker-networks.sh [OPTIONS]
  Windows       get-docker-networks.bat [OPTIONS]
  PowerShell    .\get-docker-networks.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Show the containers attached to this network (for
                        example kind)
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
    ./get-docker-networks.sh
    ./get-docker-networks.sh --name kind
  Windows
    get-docker-networks.bat
    get-docker-networks.bat --name kind

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  docker network inspect <name> --format {{range .Containers}}{{println .Name .IPv4Address}}{{end}}
  docker network ls --format {{.Name}}\t{{.Driver}}\t{{.Scope}}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Kind puts its node containers on a network called 'kind'. A local registry
  must be attached to the same network before the nodes can reach it by
  name.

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
  check-kind-network, connect-kind-registry, get-docker-containers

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
Initialize-Tk @{ Name = 'get-docker-networks'; Purpose = 'List Docker networks, or show which containers are attached to one network.'; Deps = 'docker' } $TkHelp
Add-TkArg 'name' 'value' '' 'str' 0 'Show the containers attached to this network (for example kind)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['name']) {
        Invoke-TkNote @("Containers attached to network '$($Opt['name'])' (name, address):")
        Invoke-TkPrint @('x', 'docker', 'network', 'inspect', "$($Opt['name'])", '--format', '{{range .Containers}}{{println .Name .IPv4Address}}{{end}}')
    } else {
        Invoke-TkTable @('NAME,DRIVER,SCOPE', 'x', 'docker', 'network', 'ls', '--format', '{{.Name}}\t{{.Driver}}\t{{.Scope}}')
    }
}

Start-Tk { Invoke-Main }
