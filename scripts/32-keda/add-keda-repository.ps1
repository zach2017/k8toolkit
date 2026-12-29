# =============================================================================
# add-keda-repository.ps1 - Add the official KEDA Helm chart repository to this computer (or refresh it).
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : local (no cluster change)
# Help      : .\add-keda-repository.ps1 --help   (or add-keda-repository.bat /?)
#
# Generated from registry/32-keda.yaml by tools/generate.py.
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
  add-keda-repository  (version 1.0.0, category 32-keda)

PURPOSE
  Add the official KEDA Helm chart repository to this computer (or refresh
  it).

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  registers the KEDA components on this computer.

WHEN TO USE
  - A new source is needed.

USAGE
  Linux/macOS   ./add-keda-repository.sh [OPTIONS]
  Windows       add-keda-repository.bat [OPTIONS]
  PowerShell    .\add-keda-repository.ps1 [OPTIONS]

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
    ./add-keda-repository.sh
  Windows
    add-keda-repository.bat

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
  This changes only Helm's settings on this computer.
  Without internet access set INTERNAL_HELM_REPO_URL or AIRGAP_CHART_DIR in
  your profile instead.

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
  install-keda, check-keda-prerequisites, add-helm-repository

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
  docs/26-KEDA-Autoscaling.md
  https://keda.sh/docs/latest/concepts/scaling-deployments/
  https://keda.sh/docs/latest/reference/scaledobject-spec/
  https://keda.sh/docs/latest/scalers/
  https://learn.microsoft.com/azure/aks/keda-about
============================================================
'@
Initialize-Tk @{ Name = 'add-keda-repository'; Purpose = 'Add the official KEDA Helm chart repository to this computer (or refresh it).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkHelmRepoAdd @("$(Get-TkVal 'VER.keda.repo_name')", "$(Get-TkVal 'VER.keda.repo_url')")
    Invoke-TkRunCmd @('helm', 'repo', 'update', "$(Get-TkVal 'VER.keda.repo_name')")
    Invoke-TkNote @("Done. Charts: keda, keda-add-ons-http. Pinned KEDA version: $(Get-TkVal 'VER.keda.version').")
}

Start-Tk { Invoke-Main }
