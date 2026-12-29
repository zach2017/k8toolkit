# =============================================================================
# install-kiali.ps1 - Install the Kiali server with its official Helm chart (read-only, token sign-in, not exposed).
#
# Category  : 36-kiali (Kiali (service mesh console))
# Operation : CHANGE (modifies resources)
# Help      : .\install-kiali.ps1 --help   (or install-kiali.bat /?)
#
# Generated from registry/36-kiali.yaml by tools/generate.py.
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
  install-kiali  (version 1.0.0, category 36-kiali)

PURPOSE
  Install the Kiali server with its official Helm chart (read-only, token
  sign-in, not exposed).

SIMPLE EXPLANATION
  Kiali is the store's security monitor wall: one screen that shows every
  aisle, who walks where, where a queue builds up and which doors are
  locked.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-kiali.sh [OPTIONS]
  Windows       install-kiali.bat [OPTIONS]
  PowerShell    .\install-kiali.ps1 [OPTIONS]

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
    ./install-kiali.sh --dry-run
    ./install-kiali.sh
  Windows
    install-kiali.bat --dry-run
    install-kiali.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get services --namespace=<monitoring_namespace> prometheus-operated -o name
  helm upgrade --install <pinned kiali chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Settings: config/values/kiali.yaml - auth.strategy token, view_only_mode
  true (nobody can change mesh configuration from the console), Service type
  ClusterIP.
  Installed into the Istio namespace (istio-system), where Kiali expects the
  control plane.
  On AKS with the Istio add-on the control plane runs in aks-istio-system;
  set ISTIO_NAMESPACE in your profile accordingly.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list services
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
  get-kiali-status, get-kiali-login-token, port-forward-kiali,
  configure-kiali, uninstall-kiali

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
  docs/29-Kiali-and-Tracing.md
  https://kiali.io/docs/installation/installation-guide/install-with-helm/
  https://kiali.io/docs/configuration/authentication/token/
  https://kiali.io/docs/configuration/p8s-jaeger-grafana/
============================================================
'@
Initialize-Tk @{ Name = 'install-kiali'; Purpose = 'Install the Kiali server with its official Helm chart (read-only, token sign-in, not exposed).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('fn', 'tk_component_installed', 'istio'))) {
        Invoke-TkFail @('6', 'Istio is not installed in this cluster. Kiali shows the Istio mesh: install Istio first (install-istiod).')
    }
    if (-not (Test-TkOk @('k', 'get', 'services', "--namespace=$(Get-TkVal 'CFG.MONITORING_NAMESPACE')", 'prometheus-operated', '-o', 'name'))) {
        Invoke-TkWarn @("Service prometheus-operated was not found in namespace $(Get-TkVal 'CFG.MONITORING_NAMESPACE'). Kiali starts, but its graph stays empty until it can read Prometheus (install-prometheus, or configure-kiali --prometheus-address).")
    }
    Invoke-TkHelmComponent @('kiali')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: get-kiali-status, get-kiali-login-token, port-forward-kiali.')
    }
}

Start-Tk { Invoke-Main }
