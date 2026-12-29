# =============================================================================
# get-helm-version.ps1 - Show the installed Helm version and whether it is Helm 3 or Helm 4.
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\get-helm-version.ps1 --help   (or get-helm-version.bat /?)
#
# Generated from registry/16-helm.yaml by tools/generate.py.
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
  get-helm-version  (version 1.0.0, category 16-helm)

PURPOSE
  Show the installed Helm version and whether it is Helm 3 or Helm 4.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script reads the
  current Helm releases and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current Helm releases.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-helm-version.sh [OPTIONS]
  Windows       get-helm-version.bat [OPTIONS]
  PowerShell    .\get-helm-version.ps1 [OPTIONS]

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
    ./get-helm-version.sh
    ./get-helm-version.sh --output json
  Windows
    get-helm-version.bat
    get-helm-version.bat --output json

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
  Differences that matter here: Helm 4 renamed --atomic to
  --rollback-on-failure and uses server-side apply by default for new
  releases. The toolkit handles the flag names for you.

REQUIRED DEPENDENCIES
  helm

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm not found on PATH.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  check-helm, get-tool-versions, check-version-compatibility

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
  docs/12-Helm-Command-Reference.md
  https://helm.sh/docs/
  https://helm.sh/docs/topics/charts/
  https://helm.sh/docs/chart_best_practices/
  https://helm.sh/docs/faq/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'get-helm-version'; Purpose = 'Show the installed Helm version and whether it is Helm 3 or Helm 4.'; Deps = 'helm' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Helm version')
    Invoke-TkCheck @('Helm is installed', 'ok', '', '3', 'Helm was not found on PATH.', 'install-local-tool check-helm', 'fn', 'tk_tool_version', 'helm')
    Invoke-TkShow @('Version', 'x', 'helm', 'version', '--short')
    Invoke-TkShow @('Major version', 'fn', 'tk_helm_major')
    Invoke-TkCheck @('Version meets the minimum (3.14)', 'ok', '', '3', 'This Helm is older than the toolkit was written for. Upgrade it.', 'install-local-tool', 'fn', 'tk_tool_at_least', 'helm')
    Invoke-TkInfoline @("Pinned by this toolkit: Helm $(Get-TkVal 'VER.helm.version'). Helm 3 (3.14+) and Helm 4 both work.")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
