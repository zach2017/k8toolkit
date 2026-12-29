# =============================================================================
# install-istiod.ps1 - Stage 2 of the Istio installation: install the control plane (istiod).
#
# Category  : 20-istio (Istio (installation and management))
# Operation : CHANGE (modifies resources)
# Help      : .\install-istiod.ps1 --help   (or install-istiod.bat /?)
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
  install-istiod  (version 1.0.0, category 20-istio)

PURPOSE
  Stage 2 of the Istio installation: install the control plane (istiod).

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script installs the pinned version of the Istio components with Helm and
  waits until it is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-istiod.sh [OPTIONS]
  Windows       install-istiod.bat [OPTIONS]
  PowerShell    .\install-istiod.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --revision VALUE      Istio revision (for revision-based installations and
                        the AKS add-on, for example asm-1-27)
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
    ./install-istiod.sh --dry-run
    ./install-istiod.sh
    ./install-istiod.sh --profile kind --timeout 10m
    ./install-istiod.sh --revision 1-32-2 --dry-run
  Windows
    install-istiod.bat --dry-run
    install-istiod.bat
    install-istiod.bat --profile kind --timeout 10m
    install-istiod.bat --revision 1-32-2 --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition virtualservices.networking.istio.io -o name
  helm upgrade --install <pinned istiod chart from config/versions.yaml> --wait
  [--set=revision=<revision>]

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
  Settings come from config/values/istiod.yaml (access log on, small
  resource requests, metrics merging, the tracing provider).
  --revision installs a revision-based control plane: namespaces then choose
  it with the label istio.io/rev=REVISION (enable-sidecar-injection
  --revision). This allows canary upgrades with two control planes side by
  side.
  Running it again is safe (helm upgrade --install).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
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
  install-istio-base, verify-istiod, install-istio-gateway, upgrade-istiod,
  get-istio-revisions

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
Initialize-Tk @{ Name = 'install-istiod'; Purpose = 'Stage 2 of the Istio installation: install the control plane (istiod).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'revision' 'value' '' 'name' 0 'Istio revision (for revision-based installations and the AKS add-on, for example asm-1-27)'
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
        Invoke-TkFail @('17', 'AKS manages Istio in this cluster. Not installing a second control plane. Use get-aks-istio-status.')
    }
    if (-not (Test-TkOk @('k', 'get', 'customresourcedefinition', 'virtualservices.networking.istio.io', '-o', 'name'))) {
        Invoke-TkFail @('6', 'The Istio CRDs are missing. Run install-istio-base (and verify-istio-base) first.')
    }
    $a = @('istiod')
    if ($Opt['revision']) { $a += "--set=revision=$($Opt['revision'])" }
    Invoke-TkHelmComponent $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: verify-istiod, then install-istio-gateway.')
    }
}

Start-Tk { Invoke-Main }
