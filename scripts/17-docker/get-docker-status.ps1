# =============================================================================
# get-docker-status.ps1 - Check that Docker is installed, that its engine is running and how much CPU and memory it has.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\get-docker-status.ps1 --help   (or get-docker-status.bat /?)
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
  get-docker-status  (version 1.0.0, category 17-docker)

PURPOSE
  Check that Docker is installed, that its engine is running and how much
  CPU and memory it has.

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script reads the current container images and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current container images.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-docker-status.sh [OPTIONS]
  Windows       get-docker-status.bat [OPTIONS]
  PowerShell    .\get-docker-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --fail-on-warning     Return exit code 20 when warnings are found
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./get-docker-status.sh
    ./get-docker-status.sh --output json
  Windows
    get-docker-status.bat
    get-docker-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  docker info --format {{.ServerVersion}}
  docker info --format {{.OperatingSystem}} ({{.OSType}}/{{.Architecture}})
  docker info --format {{.NCPU}}
  docker info --format {{.MemTotal}}
  docker context show
  docker info --format {{.Driver}}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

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
  check-docker, get-docker-version, get-docker-disk-usage,
  check-available-memory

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
Initialize-Tk @{ Name = 'get-docker-status'; Purpose = 'Check that Docker is installed, that its engine is running and how much CPU and memory it has.'; Deps = 'docker' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Docker status')
    Invoke-TkCheck @('The docker command is installed', 'ok', '', '3', 'Docker was not found on PATH.', 'install-local-tool check-docker', 'fn', 'tk_tool_version', 'docker')
    Invoke-TkCheck @('The Docker engine is running and reachable', 'ok', '', '4', 'The docker client could not reach the engine. Start Docker Desktop (or the docker service) and try again.', 'get-docker-version check-prerequisites', 'x', 'docker', 'info', '--format', '{{.ServerVersion}}')
    Invoke-TkShow @('Engine version', 'x', 'docker', 'info', '--format', '{{.ServerVersion}}')
    Invoke-TkShow @('Operating system', 'x', 'docker', 'info', '--format', '{{.OperatingSystem}} ({{.OSType}}/{{.Architecture}})')
    Invoke-TkShow @('CPUs available to Docker', 'x', 'docker', 'info', '--format', '{{.NCPU}}')
    Invoke-TkShow @('Memory available to Docker (bytes)', 'x', 'docker', 'info', '--format', '{{.MemTotal}}')
    Invoke-TkShow @('Docker context', 'x', 'docker', 'context', 'show')
    Invoke-TkShow @('Storage driver', 'x', 'docker', 'info', '--format', '{{.Driver}}')
    Invoke-TkStat @('Running containers', 'running_containers', 'x', 'docker', 'info', '--format', '{{.ContainersRunning}}')
    Invoke-TkStat @('Images', 'images', 'x', 'docker', 'info', '--format', '{{.Images}}')
    Invoke-TkInfoline @('The full demonstration (Istio, Keycloak, PostgreSQL, monitoring, seven Java applications) is comfortable with 4 CPUs and 8 GB of memory given to Docker.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
