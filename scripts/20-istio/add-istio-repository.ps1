# =============================================================================
# add-istio-repository.ps1 - Add the official Istio Helm chart repository to this computer (or refresh it).
#
# Category  : 20-istio (Istio (installation and management))
# Operation : local (no cluster change)
# Help      : .\add-istio-repository.ps1 --help   (or add-istio-repository.bat /?)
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
  add-istio-repository  (version 1.0.0, category 20-istio)

PURPOSE
  Add the official Istio Helm chart repository to this computer (or refresh
  it).

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script registers the Istio components on this computer.

WHEN TO USE
  - A new source is needed.

USAGE
  Linux/macOS   ./add-istio-repository.sh [OPTIONS]
  Windows       add-istio-repository.bat [OPTIONS]
  PowerShell    .\add-istio-repository.ps1 [OPTIONS]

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
    ./add-istio-repository.sh
  Windows
    add-istio-repository.bat

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm repo update <repo_name>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This changes only Helm's settings on this computer, nothing in a cluster.
  In a network without internet access set INTERNAL_HELM_REPO_URL or
  AIRGAP_CHART_DIR in your profile instead (see the air-gap guide).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  get-istio-chart-versions, install-istio-base, add-helm-repository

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
Initialize-Tk @{ Name = 'add-istio-repository'; Purpose = 'Add the official Istio Helm chart repository to this computer (or refresh it).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkHelmRepoAdd @("$(Get-TkVal 'VER.istio.repo_name')", "$(Get-TkVal 'VER.istio.repo_url')")
    Invoke-TkRunCmd @('helm', 'repo', 'update', "$(Get-TkVal 'VER.istio.repo_name')")
    Invoke-TkNote @('Done. Charts available: base, istiod, gateway, cni, ztunnel. See get-istio-chart-versions.')
}

Start-Tk { Invoke-Main }
