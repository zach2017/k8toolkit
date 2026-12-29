# =============================================================================
# enable-namespace-mtls.ps1 - Set the mutual TLS mode of a namespace with a PeerAuthentication (STRICT, PERMISSIVE or DISABLE).
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : CHANGE (modifies resources)
# Help      : .\enable-namespace-mtls.ps1 --help   (or enable-namespace-mtls.bat /?)
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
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
  enable-namespace-mtls  (version 1.0.0, category 23-mtls)

PURPOSE
  Set the mutual TLS mode of a namespace with a PeerAuthentication (STRICT,
  PERMISSIVE or DISABLE).

SIMPLE EXPLANATION
  PERMISSIVE is a door that accepts visitors with and without a badge -
  useful while everyone is still getting their badge. STRICT is the same
  door once the badge is compulsory.

WHEN TO USE
  - You are ready to start using the feature.

USAGE
  Linux/macOS   ./enable-namespace-mtls.sh [OPTIONS]
  Windows       enable-namespace-mtls.bat [OPTIONS]
  PowerShell    .\enable-namespace-mtls.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --mode VALUE          Mode to set [default: profile MTLS_MODE]
  --name VALUE          Name of the PeerAuthentication [default: default]
  --force               Set STRICT although some pods have no sidecar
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
    ./enable-namespace-mtls.sh --namespace demo --mode PERMISSIVE --dry-run
    ./enable-namespace-mtls.sh --namespace demo --mode STRICT
  Windows
    enable-namespace-mtls.bat --namespace demo --mode PERMISSIVE --dry-run
    enable-namespace-mtls.bat --namespace demo --mode STRICT

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get pods -o go-template=<fields>
  kubectl apply -f <generated manifest: PeerAuthentication>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Safe order (staged): PERMISSIVE, inject every workload, check that no
  plain-text traffic is left (verify-mtls), then STRICT.
  STRICT is refused while running pods without a sidecar exist, unless
  --force is given.
  The setting applies to INCOMING connections of the namespace's workloads.
  Health probes keep working: Istio rewrites them.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods
  get, create, patch peerauthentication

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
  enable-mtls-permissive, enable-mtls-strict, enable-workload-mtls,
  get-mtls-status, verify-mtls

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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
'@
Initialize-Tk @{ Name = 'enable-namespace-mtls'; Purpose = 'Set the mutual TLS mode of a namespace with a PeerAuthentication (STRICT, PERMISSIVE or DISABLE).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'mode' 'value' '@CFG:MTLS_MODE' 'enum:STRICT,PERMISSIVE,DISABLE' 0 'Mode to set'
Add-TkArg 'name' 'value' 'default' 'k8sname' 0 'Name of the PeerAuthentication'
Add-TkArg 'force' 'flag' '' '' 0 'Set STRICT although some pods have no sidecar'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_no_sidecar_pods = (@'
{{range $p := .items}}{{if eq .status.phase "Running"}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_pa_ns = (@'
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  mtls:
    mode: %{mode}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkGuardNamespace @("$(Get-TkVal 'NS')")
    if ("$($Opt['mode'])" -ceq 'STRICT') {
        $Opt['bare'] = Get-TkValueTry @('tpl', $Tpl_no_sidecar_pods, 'pods')
        if ($Opt['bare']) {
            if (-not $Opt['force']) {
                Invoke-TkFail @('17', "These running pods have no sidecar and would be cut off from every STRICT workload (and Services they call would refuse them): $($Opt['bare']). Inject them first (restart-injected-deployment), or pass --force.")
            }
            Invoke-TkWarn @("Pods without a sidecar will be refused by workloads in $(Get-TkVal 'NS'): $($Opt['bare'])")
        }
    }
    if ("$($Opt['mode'])" -ceq 'DISABLE') {
        Invoke-TkWarn @("DISABLE switches mesh encryption and workload identity OFF for namespace $(Get-TkVal 'NS').")
    }
    Invoke-TkApply @($Tpl_pa_ns)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Mode $($Opt['mode']) is set for namespace $(Get-TkVal 'NS'). Verify: verify-mtls --namespace $(Get-TkVal 'NS')")
    }
}

Start-Tk { Invoke-Main }
