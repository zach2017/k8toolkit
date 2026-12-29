# =============================================================================
# disable-sidecar-injection.ps1 - Remove the injection labels from a namespace so that new pods get no sidecar.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : CHANGE (modifies resources)
# Help      : .\disable-sidecar-injection.ps1 --help   (or disable-sidecar-injection.bat /?)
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
  disable-sidecar-injection  (version 1.0.0, category 20-istio)

PURPOSE
  Remove the injection labels from a namespace so that new pods get no
  sidecar.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script switches a feature off for the Istio components.

WHEN TO USE
  - The feature causes trouble or is no longer wanted.

USAGE
  Linux/macOS   ./disable-sidecar-injection.sh [OPTIONS]
  Windows       disable-sidecar-injection.bat [OPTIONS]
  PowerShell    .\disable-sidecar-injection.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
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
    ./disable-sidecar-injection.sh --namespace demo --dry-run
    ./disable-sidecar-injection.sh --namespace demo
  Windows
    disable-sidecar-injection.bat --namespace demo --dry-run
    disable-sidecar-injection.bat --namespace demo

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl label namespace <ns> istio-injection- istio.io/rev- (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  patch namespace

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  enable-sidecar-injection, check-sidecar-injection, restart-deployment,
  diagnose-mtls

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
Initialize-Tk @{ Name = 'disable-sidecar-injection'; Purpose = 'Remove the injection labels from a namespace so that new pods get no sidecar.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkGuardNamespace @("$(Get-TkVal 'NS')")
    Invoke-TkCmutate @("Disable sidecar injection in namespace $(Get-TkVal 'NS')", 'label', 'namespace', "$(Get-TkVal 'NS')", 'istio-injection-', 'istio.io/rev-')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Done. Running pods KEEP their sidecars until they are restarted (restart-deployment).')
        Invoke-TkWarn @('Pods without a sidecar cannot talk to workloads that require mutual TLS (PeerAuthentication STRICT).')
    }
}

Start-Tk { Invoke-Main }
