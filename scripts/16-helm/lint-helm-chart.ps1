# =============================================================================
# lint-helm-chart.ps1 - Check a local chart for mistakes (helm lint), optionally with values files.
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\lint-helm-chart.ps1 --help   (or lint-helm-chart.bat /?)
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
  lint-helm-chart  (version 1.0.0, category 16-helm)

PURPOSE
  Check a local chart for mistakes (helm lint), optionally with values
  files.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script proofreads
  the Helm releases for mistakes.

WHEN TO USE
  - Before committing or installing.

USAGE
  Linux/macOS   ./lint-helm-chart.sh [OPTIONS]
  Windows       lint-helm-chart.bat [OPTIONS]
  PowerShell    .\lint-helm-chart.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --chart VALUE         Chart folder [default: ./helm/java-application]
  --values VALUE        Values file to lint with (repeatable)
  --strict              Treat warnings as errors
  --dependency-update   Download the chart's dependencies first (helm
                        dependency update)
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
    ./lint-helm-chart.sh --chart ./helm/java-application
    ./lint-helm-chart.sh --chart ./helm/keycloak --values ./helm/keycloak/values-kind.yaml --strict
  Windows
    lint-helm-chart.bat --chart .\helm/java-application
    lint-helm-chart.bat --chart .\helm/keycloak --values .\helm/keycloak/values-kind.yaml --strict

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm dependency update <chart>
  helm lint <chart> [--values=<_>] [--strict]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  helm lint also checks the values against the chart's values.schema.json.
  A clean lint does not prove the chart installs; run validate-helm-chart
  for a server-side check.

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
  validate-helm-chart, template-helm-chart, run-helm-tests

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
Initialize-Tk @{ Name = 'lint-helm-chart'; Purpose = 'Check a local chart for mistakes (helm lint), optionally with values files.'; Deps = 'helm' } $TkHelp
Add-TkArg 'chart' 'value' './helm/java-application' 'dir' 0 'Chart folder'
Add-TkArg 'values' 'multi' '' 'file' 0 'Values file to lint with (repeatable)'
Add-TkArg 'strict' 'flag' '' '' 0 'Treat warnings as errors'
Add-TkArg 'dependency-update' 'flag' '' '' 0 'Download the chart''s dependencies first (helm dependency update)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['dependency-update']) {
        Invoke-TkRunCmd @('helm', 'dependency', 'update', "$($Opt['chart'])")
    }
    $a = @('helm', 'lint', "$($Opt['chart'])")
    foreach ($i in (Get-TkItems $Opt['values'])) { $a += "--values=$($i)" }
    if ($Opt['strict']) { $a += '--strict' }
    Invoke-TkRunCmd $a
}

Start-Tk { Invoke-Main }
