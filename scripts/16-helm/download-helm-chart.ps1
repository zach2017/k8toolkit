# =============================================================================
# download-helm-chart.ps1 - Download one pinned chart version as a .tgz file (for review or for air-gapped use).
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\download-helm-chart.ps1 --help   (or download-helm-chart.bat /?)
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
  download-helm-chart  (version 1.0.0, category 16-helm)

PURPOSE
  Download one pinned chart version as a .tgz file (for review or for
  air-gapped use).

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script downloads the
  Helm releases to this computer.

WHEN TO USE
  - You are preparing an offline bundle.
  - You want to inspect something before installing it.

USAGE
  Linux/macOS   ./download-helm-chart.sh --chart VALUE --chart-version VALUE [OPTIONS]
  Windows       download-helm-chart.bat --chart VALUE --chart-version VALUE [OPTIONS]
  PowerShell    .\download-helm-chart.ps1 --chart VALUE --chart-version VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --chart VALUE         Chart: a local folder or .tgz file, REPO/NAME, or an
                        oci:// address
  --chart-version VALUE Chart version to download

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder for the downloaded file [default:
                        ./output/charts]
  --untar               Also unpack the chart into the folder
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
    ./download-helm-chart.sh --chart kedacore/keda --chart-version 2.21.2
    ./download-helm-chart.sh --chart oci://registry-1.docker.io/bitnamicharts/redis --chart-version 1.0.0 --output-dir ./output/offline-bundle/charts --untar
  Windows
    download-helm-chart.bat --chart kedacore/keda --chart-version 2.21.2
    download-helm-chart.bat --chart oci://registry-1.docker.io/bitnamicharts/redis --chart-version 1.0.0 --output-dir .\output/offline-bundle/charts --untar

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm pull <chart> --version=<chart-version> --destination=<output-dir> [--untar]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The output folder must exist.
  For a complete offline bundle of every chart the toolkit needs use
  download-required-charts.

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
  download-required-charts, get-helm-default-values, get-helm-chart-versions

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
Initialize-Tk @{ Name = 'download-helm-chart'; Purpose = 'Download one pinned chart version as a .tgz file (for review or for air-gapped use).'; Deps = 'helm' } $TkHelp
Add-TkArg 'chart' 'value' '' 'str' 1 'Chart: a local folder or .tgz file, REPO/NAME, or an oci:// address'
Add-TkArg 'chart-version' 'value' '' 'version' 1 'Chart version to download'
Add-TkArg 'output-dir' 'value' './output/charts' 'path' 0 'Folder for the downloaded file'
Add-TkArg 'untar' 'flag' '' '' 0 'Also unpack the chart into the folder'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('helm', 'pull', "$($Opt['chart'])", "--version=$($Opt['chart-version'])", "--destination=$($Opt['output-dir'])")
    if ($Opt['untar']) { $a += '--untar' }
    Invoke-TkRunCmd $a
    Invoke-TkNote @("Saved $($Opt['chart']) $($Opt['chart-version']) to $($Opt['output-dir']).")
}

Start-Tk { Invoke-Main }
