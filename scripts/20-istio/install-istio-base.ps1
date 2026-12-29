# =============================================================================
# install-istio-base.ps1 - Stage 1 of the Istio installation: install the base chart (CRDs and cluster-wide resources).
#
# Category  : 20-istio (Istio (installation and management))
# Operation : CHANGE (modifies resources)
# Help      : .\install-istio-base.ps1 --help   (or install-istio-base.bat /?)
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
  install-istio-base  (version 1.0.0, category 20-istio)

PURPOSE
  Stage 1 of the Istio installation: install the base chart (CRDs and
  cluster-wide resources).

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script installs the pinned version of the Istio components with Helm and
  waits until it is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-istio-base.sh [OPTIONS]
  Windows       install-istio-base.bat [OPTIONS]
  PowerShell    .\install-istio-base.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./install-istio-base.sh --dry-run
    ./install-istio-base.sh
    ./install-istio-base.sh --profile kind --timeout 5m
  Windows
    install-istio-base.bat --dry-run
    install-istio-base.bat
    install-istio-base.bat --profile kind --timeout 5m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create namespace <istio_namespace> --dry-run=client -o yaml | kubectl apply -f -
  helm upgrade --install <pinned istio chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  If AKS manages Istio (get-aks-istio-status, detect-istio-installation),
  this script stops with exit code 17 instead of installing a second control
  plane.
  The chart version is pinned in config/versions.yaml (see
  VERSION-MATRIX.md). --chart-version overrides it; use a version that
  supports your Kubernetes version.
  Running it again is safe (helm upgrade --install).
  The CRDs stay in the cluster when the release is removed;
  uninstall-istio-base explains how to remove them.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, create, patch namespace
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  check-istio-prerequisites, verify-istio-base, install-istiod,
  uninstall-istio-base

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
Initialize-Tk @{ Name = 'install-istio-base'; Purpose = 'Stage 1 of the Istio installation: install the base chart (CRDs and cluster-wide resources).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('fn', 'tk_component_managed', 'istio'))) {
        Invoke-TkFail @('17', 'AKS manages Istio in this cluster. Not installing a second one. Use get-aks-istio-status.')
    }
    Invoke-TkCensure @("Namespace $(Get-TkVal 'CFG.ISTIO_NAMESPACE')", 'namespace', "$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
    Invoke-TkHelmComponent @('istio')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: verify-istio-base, then install-istiod.')
    }
}

Start-Tk { Invoke-Main }
