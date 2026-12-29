# =============================================================================
# search-helm-chart.ps1 - Search the configured repositories (or Artifact Hub) for a chart.
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\search-helm-chart.ps1 --help   (or search-helm-chart.bat /?)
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
  search-helm-chart  (version 1.0.0, category 16-helm)

PURPOSE
  Search the configured repositories (or Artifact Hub) for a chart.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script looks through
  the Helm releases for the text you give it.

WHEN TO USE
  - You know what you are looking for but not where it is.

USAGE
  Linux/macOS   ./search-helm-chart.sh --search VALUE [OPTIONS]
  Windows       search-helm-chart.bat --search VALUE [OPTIONS]
  PowerShell    .\search-helm-chart.ps1 --search VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --search VALUE        Text to look for

OPTIONAL ARGUMENTS
  --versions            List every version instead of only the newest
  --hub                 Search Artifact Hub on the internet instead of the
                        local repositories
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
    ./search-helm-chart.sh --search keycloak
    ./search-helm-chart.sh --search kube-prometheus-stack --versions
    ./search-helm-chart.sh --search keda --hub
  Windows
    search-helm-chart.bat --search keycloak
    search-helm-chart.bat --search kube-prometheus-stack --versions
    search-helm-chart.bat --search keda --hub

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm search hub <search> --max-col-width=60
  helm search repo <search> [--versions] --max-col-width=60

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Run update-helm-repositories first to search current chart lists.
  --hub needs internet access.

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
  get-helm-chart-versions, get-helm-default-values, update-helm-repositories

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
Initialize-Tk @{ Name = 'search-helm-chart'; Purpose = 'Search the configured repositories (or Artifact Hub) for a chart.'; Deps = 'helm' } $TkHelp
Add-TkArg 'search' 'value' '' 'str' 1 'Text to look for'
Add-TkArg 'versions' 'flag' '' '' 0 'List every version instead of only the newest'
Add-TkArg 'hub' 'flag' '' '' 0 'Search Artifact Hub on the internet instead of the local repositories'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['hub']) {
        Invoke-TkRunCmd @('helm', 'search', 'hub', "$($Opt['search'])", '--max-col-width=60')
    } else {
        $a = @('helm', 'search', 'repo', "$($Opt['search'])")
        if ($Opt['versions']) { $a += '--versions' }
        $a += '--max-col-width=60'
        Invoke-TkRunCmd $a
    }
}

Start-Tk { Invoke-Main }
