# =============================================================================
# get-docker-version.ps1 - Show the versions of the Docker client, the Docker engine and the Buildx plugin.
#
# Category  : 17-docker (Docker)
# Operation : local (no cluster change)
# Help      : .\get-docker-version.ps1 --help   (or get-docker-version.bat /?)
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
  get-docker-version  (version 1.0.0, category 17-docker)

PURPOSE
  Show the versions of the Docker client, the Docker engine and the Buildx
  plugin.

SIMPLE EXPLANATION
  A container image is like a sealed box with a uniform, tools and
  instructions for one job: open it anywhere and the employee can start
  working. This script reads the current container images and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current container images.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-docker-version.sh [OPTIONS]
  Windows       get-docker-version.bat [OPTIONS]
  PowerShell    .\get-docker-version.ps1 [OPTIONS]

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
    ./get-docker-version.sh
    ./get-docker-version.sh --output json
  Windows
    get-docker-version.bat
    get-docker-version.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  docker version --format {{.Client.Version}}
  docker version --format {{.Server.Version}}
  docker version --format {{.Server.APIVersion}}
  docker buildx version
  docker compose version --short

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  UNKNOWN for Engine means the engine is not running. UNKNOWN for Buildx or
  Compose means the plugin is not installed; only Buildx matters here
  (build-multiarch-image).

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
  get-docker-status, check-docker, get-tool-versions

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
Initialize-Tk @{ Name = 'get-docker-version'; Purpose = 'Show the versions of the Docker client, the Docker engine and the Buildx plugin.'; Deps = 'docker' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Docker version')
    Invoke-TkShow @('Client', 'x', 'docker', 'version', '--format', '{{.Client.Version}}')
    Invoke-TkShow @('Engine (server)', 'x', 'docker', 'version', '--format', '{{.Server.Version}}')
    Invoke-TkShow @('API version', 'x', 'docker', 'version', '--format', '{{.Server.APIVersion}}')
    Invoke-TkShow @('Buildx', 'x', 'docker', 'buildx', 'version')
    Invoke-TkShow @('Compose', 'x', 'docker', 'compose', 'version', '--short')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
