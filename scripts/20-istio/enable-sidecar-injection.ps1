# =============================================================================
# enable-sidecar-injection.ps1 - Label a namespace so that new pods in it get an Istio sidecar.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : CHANGE (modifies resources)
# Help      : .\enable-sidecar-injection.ps1 --help   (or enable-sidecar-injection.bat /?)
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
  enable-sidecar-injection  (version 1.0.0, category 20-istio)

PURPOSE
  Label a namespace so that new pods in it get an Istio sidecar.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script switches a feature on for the Istio components.

WHEN TO USE
  - You are ready to start using the feature.

USAGE
  Linux/macOS   ./enable-sidecar-injection.sh [OPTIONS]
  Windows       enable-sidecar-injection.bat [OPTIONS]
  PowerShell    .\enable-sidecar-injection.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --revision VALUE      Istio revision (for revision-based installations and
                        the AKS add-on, for example asm-1-27)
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
    ./enable-sidecar-injection.sh --namespace demo --dry-run
    ./enable-sidecar-injection.sh --namespace demo
    ./enable-sidecar-injection.sh --namespace demo --revision asm-1-27
  Windows
    enable-sidecar-injection.bat --namespace demo --dry-run
    enable-sidecar-injection.bat --namespace demo
    enable-sidecar-injection.bat --namespace demo --revision asm-1-27

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get namespace aks-istio-system -o name
  kubectl label namespace <ns> istio.io/rev=<revision> istio-injection- --overwrite (adds
  --dry-run=server with --dry-run)
  kubectl label namespace <ns> istio-injection=enabled istio.io/rev- --overwrite (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Only the namespace label changes. No pod is restarted by this script.
  Protected namespaces (kube-system and others in PROTECTED_NAMESPACES) are
  refused: injecting sidecars into system components can break the cluster.
  Do not inject the database namespace: PostgreSQL in this toolkit runs
  without a sidecar on purpose.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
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
  check-sidecar-injection, restart-injected-deployment, verify-sidecars,
  disable-sidecar-injection, get-istio-revisions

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
Initialize-Tk @{ Name = 'enable-sidecar-injection'; Purpose = 'Label a namespace so that new pods in it get an Istio sidecar.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'revision' 'value' '' 'name' 0 'Istio revision (for revision-based installations and the AKS add-on, for example asm-1-27)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkGuardNamespace @("$(Get-TkVal 'NS')")
    $Opt['mode'] = Get-TkValueTry @('ctpl', '{{with index .metadata.labels "istio.io/dataplane-mode"}}{{.}}{{end}}', 'namespace', "$(Get-TkVal 'NS')")
    if ("$($Opt['mode'])" -ceq 'ambient') {
        Invoke-TkFail @('17', "Namespace $(Get-TkVal 'NS') is in ambient mode (istio.io/dataplane-mode=ambient). Sidecar and ambient must not be mixed. Remove that label first if you really want sidecars.")
    }
    if (-not $Opt['revision']) {
        if ((Test-TkOk @('k', 'get', 'namespace', 'aks-istio-system', '-o', 'name'))) {
            Invoke-TkFail @('2', 'AKS manages Istio here: injection needs the revision label. Run get-istio-revisions and pass --revision (for example asm-1-27).')
        }
    }
    if ($Opt['revision']) {
        Invoke-TkCmutate @("Enable sidecar injection (revision $($Opt['revision'])) in namespace $(Get-TkVal 'NS')", 'label', 'namespace', "$(Get-TkVal 'NS')", "istio.io/rev=$($Opt['revision'])", 'istio-injection-', '--overwrite')
    } else {
        Invoke-TkCmutate @("Enable sidecar injection in namespace $(Get-TkVal 'NS')", 'label', 'namespace', "$(Get-TkVal 'NS')", 'istio-injection=enabled', 'istio.io/rev-', '--overwrite')
    }
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Done. Pods that already run keep running WITHOUT a sidecar until they are restarted: restart-injected-deployment --namespace $(Get-TkVal 'NS')")
    }
}

Start-Tk { Invoke-Main }
