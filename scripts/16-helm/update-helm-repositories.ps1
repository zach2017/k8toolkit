# =============================================================================
# update-helm-repositories.ps1 - Download the newest chart lists of the configured repositories.
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\update-helm-repositories.ps1 --help   (or update-helm-repositories.bat /?)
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
  update-helm-repositories  (version 1.0.0, category 16-helm)

PURPOSE
  Download the newest chart lists of the configured repositories.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script changes
  existing Helm releases.

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-helm-repositories.sh [OPTIONS]
  Windows       update-helm-repositories.bat [OPTIONS]
  PowerShell    .\update-helm-repositories.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Only this repository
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
    ./update-helm-repositories.sh
    ./update-helm-repositories.sh --name prometheus-community
  Windows
    update-helm-repositories.bat
    update-helm-repositories.bat --name prometheus-community

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm repo update [<name>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This only refreshes the catalog on your computer. It does not upgrade
  anything in the cluster.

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
  list-helm-repositories, search-helm-chart, get-helm-chart-versions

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
Initialize-Tk @{ Name = 'update-helm-repositories'; Purpose = 'Download the newest chart lists of the configured repositories.'; Deps = 'helm' } $TkHelp
Add-TkArg 'name' 'value' '' 'name' 0 'Only this repository'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('helm', 'repo', 'update')
    if ($Opt['name']) { $a += "$($Opt['name'])" }
    Invoke-TkRunCmd $a
}

Start-Tk { Invoke-Main }
