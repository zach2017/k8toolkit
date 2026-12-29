# =============================================================================
# get-istio-chart-versions.ps1 - List the chart versions that the Istio repository offers, newest first.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : local (no cluster change)
# Help      : .\get-istio-chart-versions.ps1 --help   (or get-istio-chart-versions.bat /?)
#
# Generated from registry/20-istio.yaml by tools/generate.py.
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
  get-istio-chart-versions  (version 1.0.0, category 20-istio)

PURPOSE
  List the chart versions that the Istio repository offers, newest first.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script reads the current Istio components and shows them, so you can see
  what exists and how it is doing.

WHEN TO USE
  - You want to see the current Istio components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-istio-chart-versions.sh [OPTIONS]
  Windows       get-istio-chart-versions.bat [OPTIONS]
  PowerShell    .\get-istio-chart-versions.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --chart VALUE         Which Istio chart [default: istiod]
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
    ./get-istio-chart-versions.sh
    ./get-istio-chart-versions.sh --chart gateway
  Windows
    get-istio-chart-versions.bat
    get-istio-chart-versions.bat --chart gateway

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm search repo <repo_name>/<chart> --versions --max-col-width=60

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Run add-istio-repository first.
  Check the Kubernetes versions an Istio release supports before choosing it
  (istio.io, supported releases).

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
  add-istio-repository, get-istio-version, upgrade-istiod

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
  docs/15-Istio-Installation.md
  https://istio.io/latest/docs/setup/install/helm/
  https://istio.io/latest/docs/setup/upgrade/helm/
  https://istio.io/latest/docs/releases/supported-releases/
  https://learn.microsoft.com/azure/aks/istio-about
============================================================
'@
Initialize-Tk @{ Name = 'get-istio-chart-versions'; Purpose = 'List the chart versions that the Istio repository offers, newest first.'; Deps = 'helm' } $TkHelp
Add-TkArg 'chart' 'value' 'istiod' 'enum:base,istiod,gateway,cni,ztunnel' 0 'Which Istio chart'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRunCmd @('helm', 'search', 'repo', "$(Get-TkVal 'VER.istio.repo_name')/$($Opt['chart'])", '--versions', '--max-col-width=60')
    Invoke-TkNote @("Pinned in this toolkit: $(Get-TkVal 'VER.istio.version'). Use the SAME version for base, istiod and gateway.")
}

Start-Tk { Invoke-Main }
