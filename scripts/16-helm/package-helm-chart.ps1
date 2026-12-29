# =============================================================================
# package-helm-chart.ps1 - Package a local chart folder into a versioned .tgz file.
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\package-helm-chart.ps1 --help   (or package-helm-chart.bat /?)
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
  package-helm-chart  (version 1.0.0, category 16-helm)

PURPOSE
  Package a local chart folder into a versioned .tgz file.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script packs the
  Helm releases into one file.

WHEN TO USE
  - You want to publish or move the chart.

USAGE
  Linux/macOS   ./package-helm-chart.sh --chart VALUE [OPTIONS]
  Windows       package-helm-chart.bat --chart VALUE [OPTIONS]
  PowerShell    .\package-helm-chart.ps1 --chart VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --chart VALUE         Chart folder

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder for the package [default: ./output/charts]
  --chart-version VALUE Override the chart version
  --app-version VALUE   Override the appVersion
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
    ./package-helm-chart.sh --chart ./helm/java-application
    ./package-helm-chart.sh --chart ./helm/keycloak --chart-version 1.0.1 --output-dir ./output/offline-bundle/charts
  Windows
    package-helm-chart.bat --chart .\helm/java-application
    package-helm-chart.bat --chart .\helm/keycloak --chart-version 1.0.1 --output-dir .\output/offline-bundle/charts

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm package <chart> --destination=<output-dir> [--version=<chart-version>]
  [--app-version=<app-version>] [--dependency-update]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The package can be pushed to an OCI registry with 'helm push FILE
  oci://REGISTRY/charts' or copied into AIRGAP_CHART_DIR.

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
  lint-helm-chart, download-helm-chart, generate-offline-bundle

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
Initialize-Tk @{ Name = 'package-helm-chart'; Purpose = 'Package a local chart folder into a versioned .tgz file.'; Deps = 'helm' } $TkHelp
Add-TkArg 'chart' 'value' '' 'dir' 1 'Chart folder'
Add-TkArg 'output-dir' 'value' './output/charts' 'path' 0 'Folder for the package'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Override the chart version'
Add-TkArg 'app-version' 'value' '' 'str' 0 'Override the appVersion'
Add-TkArg 'dependency-update' 'flag' '' '' 0 'Download the chart''s dependencies first (helm dependency update)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('helm', 'package', "$($Opt['chart'])", "--destination=$($Opt['output-dir'])")
    if ($Opt['chart-version']) { $a += "--version=$($Opt['chart-version'])" }
    if ($Opt['app-version']) { $a += "--app-version=$($Opt['app-version'])" }
    if ($Opt['dependency-update']) { $a += '--dependency-update' }
    Invoke-TkRunCmd $a
}

Start-Tk { Invoke-Main }
