# =============================================================================
# check-docker.ps1 - Check that Docker is installed and new enough.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\check-docker.ps1 --help   (or check-docker.bat /?)
#
# Generated from registry/00-prerequisites.yaml by tools/generate.py.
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
  check-docker  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check that Docker is installed and new enough.

SIMPLE EXPLANATION
  Before a grocery store can open, the tills and the scales must work. This
  script checks one tool: Docker is used to build, tag, push and load
  container images. It tells you whether the tool is installed, which
  version you have and which version is the minimum.

WHEN TO USE
  - Before using scripts that need Docker.
  - After installing or upgrading Docker.

USAGE
  Linux/macOS   ./check-docker.sh [OPTIONS]
  Windows       check-docker.bat [OPTIONS]
  PowerShell    .\check-docker.ps1 [OPTIONS]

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
    ./check-docker.sh
    ./check-docker.sh --output json
  Windows
    check-docker.bat
    check-docker.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  docker info --format {{.ServerVersion}}

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: docker, kubectl.

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  check-prerequisites, get-tool-versions, install-local-tool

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
  docs/03-Tool-Installation.md
  https://kubernetes.io/docs/tasks/tools/
  https://helm.sh/docs/intro/install/
============================================================
'@
Initialize-Tk @{ Name = 'check-docker'; Purpose = 'Check that Docker is installed and new enough.'; Deps = '' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Docker check')
    Invoke-TkCheck @('Docker is installed', 'ok', '', '3', 'Docker was not found on PATH. It is used to build, tag, push and load container images.', 'install-local-tool get-tool-versions', 'fn', 'tk_tool_version', 'docker')
    if ((Test-TkOk @('has', 'docker'))) {
        Invoke-TkShow @('Installed version', 'fn', 'tk_tool_version', 'docker')
        Invoke-TkShow @('Location', 'fn', 'tk_tool_path', 'docker')
        Invoke-TkCheck @('Version meets the minimum', 'ok', '', '3', 'The installed version is older than the minimum this toolkit was written for. Upgrade it.', 'install-local-tool', 'fn', 'tk_tool_at_least', 'docker')
        Invoke-TkWcheck @('Docker daemon is running', 'ok', '', '4', 'The docker client is installed but the daemon did not answer. Start Docker Desktop or the docker service.', 'get-docker-status', 'x', 'docker', 'info', '--format', '{{.ServerVersion}}')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
