# =============================================================================
# upgrade-istio-gateway.ps1 - Upgrade the Istio ingress gateway release to the pinned (or given) chart version.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : CHANGE (modifies resources)
# Help      : .\upgrade-istio-gateway.ps1 --help   (or upgrade-istio-gateway.bat /?)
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
  upgrade-istio-gateway  (version 1.0.0, category 20-istio)

PURPOSE
  Upgrade the Istio ingress gateway release to the pinned (or given) chart
  version.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script moves the Istio components to the pinned version with Helm.

WHEN TO USE
  - A newer pinned version or new settings must be rolled out.

USAGE
  Linux/macOS   ./upgrade-istio-gateway.sh [OPTIONS]
  Windows       upgrade-istio-gateway.bat [OPTIONS]
  PowerShell    .\upgrade-istio-gateway.ps1 [OPTIONS]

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
    ./upgrade-istio-gateway.sh --dry-run
    ./upgrade-istio-gateway.sh --chart-version 1.32.2 --dry-run
    ./upgrade-istio-gateway.sh --timeout 10m
  Windows
    upgrade-istio-gateway.bat --dry-run
    upgrade-istio-gateway.bat --chart-version 1.32.2 --dry-run
    upgrade-istio-gateway.bat --timeout 10m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<istio_gateway_namespace>
  helm upgrade --install <pinned istio_gateway chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: The upgrade is rolling. Sidecars keep working while
  istiod restarts; they only miss configuration updates for a moment..
  Administrator permissions: required (cluster-admin or equivalent).
  If AKS manages Istio (get-aks-istio-status, detect-istio-installation),
  this script stops with exit code 17 instead of installing a second control
  plane.
  Upgrade ORDER: base, then istiod, then the gateway, then restart workloads
  so that sidecars pick up the new proxy version.
  Upgrade ONE minor version at a time (1.31 to 1.32, not 1.30 to 1.32) and
  read the upgrade notes of the release first.
  Run with --dry-run first: Helm renders the new manifests and the API
  server validates them without changing anything.
  For a canary upgrade install a second control plane instead:
  install-istiod --revision NEW (see get-istio-revisions).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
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
  get-istio-version, get-istio-chart-versions, verify-istiod,
  verify-istio-gateway, rollback-helm-release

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
Initialize-Tk @{ Name = 'upgrade-istio-gateway'; Purpose = 'Upgrade the Istio ingress gateway release to the pinned (or given) chart version.'; Deps = 'helm kubectl' } $TkHelp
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
        Invoke-TkFail @('17', 'AKS manages Istio in this cluster. Upgrade it with az aks mesh upgrade, not with this script.')
    }
    if (-not (Test-TkOk @('h', 'status', "$(Get-TkVal 'VER.istio_gateway.release')", "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')"))) {
        Invoke-TkWarn @("Release $(Get-TkVal 'VER.istio_gateway.release') was not found in namespace $(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE'); this will be a fresh installation.")
    }
    Invoke-TkHelmComponent @('istio_gateway')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: verify-istio-gateway.')
    }
}

Start-Tk { Invoke-Main }
