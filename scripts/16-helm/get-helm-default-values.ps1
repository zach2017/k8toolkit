# =============================================================================
# get-helm-default-values.ps1 - Print the default values of a chart (the settings you can override).
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\get-helm-default-values.ps1 --help   (or get-helm-default-values.bat /?)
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
  get-helm-default-values  (version 1.0.0, category 16-helm)

PURPOSE
  Print the default values of a chart (the settings you can override).

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script reads the
  current Helm releases and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current Helm releases.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-helm-default-values.sh --chart VALUE [OPTIONS]
  Windows       get-helm-default-values.bat --chart VALUE [OPTIONS]
  PowerShell    .\get-helm-default-values.ps1 --chart VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --chart VALUE         Chart: a local folder or .tgz file, REPO/NAME, or an
                        oci:// address

OPTIONAL ARGUMENTS
  --chart-version VALUE Chart version (required for remote charts)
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
    ./get-helm-default-values.sh --chart ./helm/java-application
    ./get-helm-default-values.sh --chart kedacore/keda --chart-version 2.21.2 --output-file ./output/keda-defaults.yaml
  Windows
    get-helm-default-values.bat --chart .\helm/java-application
    get-helm-default-values.bat --chart kedacore/keda --chart-version 2.21.2 --output-file .\output/keda-defaults.yaml

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm show values <chart> [--version=<chart-version>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Remote charts must be pinned with --chart-version. 'latest' is never used,
  so that today's install and next month's install are the same.
  Copy only the settings you want to change into your own values file; do
  not copy the whole file.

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
  get-helm-release-values, template-helm-chart, lint-helm-chart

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
Initialize-Tk @{ Name = 'get-helm-default-values'; Purpose = 'Print the default values of a chart (the settings you can override).'; Deps = 'helm' } $TkHelp
Add-TkArg 'chart' 'value' '' 'str' 1 'Chart: a local folder or .tgz file, REPO/NAME, or an oci:// address'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Chart version (required for remote charts)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['chart-version']) {
        if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['chart'])"))) {
            Invoke-TkFail @('2', 'Remote charts must be pinned: add --chart-version VERSION.')
        }
    }
    $a = @('helm', 'show', 'values', "$($Opt['chart'])")
    if ($Opt['chart-version']) { $a += "--version=$($Opt['chart-version'])" }
    Invoke-TkRunCmd $a
}

Start-Tk { Invoke-Main }
