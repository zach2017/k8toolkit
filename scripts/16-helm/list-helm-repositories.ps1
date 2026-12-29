# =============================================================================
# list-helm-repositories.ps1 - List the chart repositories configured on this computer.
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\list-helm-repositories.ps1 --help   (or list-helm-repositories.bat /?)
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
  list-helm-repositories  (version 1.0.0, category 16-helm)

PURPOSE
  List the chart repositories configured on this computer.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script lists the
  Helm releases that exist right now.

WHEN TO USE
  - You want an overview of the Helm releases.
  - You need a name to pass to another script.

USAGE
  Linux/macOS   ./list-helm-repositories.sh [OPTIONS]
  Windows       list-helm-repositories.bat [OPTIONS]
  PowerShell    .\list-helm-repositories.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./list-helm-repositories.sh
  Windows
    list-helm-repositories.bat

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm repo list

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Repositories are stored in your user profile, not in the cluster.
  Charts from oci:// registries need no repository entry.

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
  add-helm-repository, update-helm-repositories, search-helm-chart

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
Initialize-Tk @{ Name = 'list-helm-repositories'; Purpose = 'List the chart repositories configured on this computer.'; Deps = 'helm' } $TkHelp
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('x', 'helm', 'repo', 'list'))) {
        Invoke-TkRunCmd @('helm', 'repo', 'list')
    } else {
        Invoke-TkNote @('No chart repositories are configured yet. Add one with add-helm-repository.')
    }
}

Start-Tk { Invoke-Main }
