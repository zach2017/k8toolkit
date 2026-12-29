# =============================================================================
# check-helm.ps1 - Check that Helm is installed and new enough.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\check-helm.ps1 --help   (or check-helm.bat /?)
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
  check-helm  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check that Helm is installed and new enough.

SIMPLE EXPLANATION
  Before a grocery store can open, the tills and the scales must work. This
  script checks one tool: Helm is the package manager used to install
  components and applications. It tells you whether the tool is installed,
  which version you have and which version is the minimum.

WHEN TO USE
  - Before using scripts that need Helm.
  - After installing or upgrading Helm.

USAGE
  Linux/macOS   ./check-helm.sh [OPTIONS]
  Windows       check-helm.bat [OPTIONS]
  PowerShell    .\check-helm.ps1 [OPTIONS]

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
    ./check-helm.sh
    ./check-helm.sh --output json
  Windows
    check-helm.bat
    check-helm.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm version --short

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: helm, kubectl.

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
Initialize-Tk @{ Name = 'check-helm'; Purpose = 'Check that Helm is installed and new enough.'; Deps = '' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Helm check')
    Invoke-TkCheck @('Helm is installed', 'ok', '', '3', 'Helm was not found on PATH. It is the package manager used to install components and applications.', 'install-local-tool get-tool-versions', 'fn', 'tk_tool_version', 'helm')
    if ((Test-TkOk @('has', 'helm'))) {
        Invoke-TkShow @('Installed version', 'fn', 'tk_tool_version', 'helm')
        Invoke-TkShow @('Location', 'fn', 'tk_tool_path', 'helm')
        Invoke-TkCheck @('Version meets the minimum', 'ok', '', '3', 'The installed version is older than the minimum this toolkit was written for. Upgrade it.', 'install-local-tool', 'fn', 'tk_tool_at_least', 'helm')
        Invoke-TkShow @('Helm major version (3 and 4 are supported)', 'x', 'helm', 'version', '--short')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
