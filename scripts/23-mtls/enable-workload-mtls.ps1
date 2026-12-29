# =============================================================================
# enable-workload-mtls.ps1 - Set the mutual TLS mode of one workload, optionally with a different mode for single ports.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : CHANGE (modifies resources)
# Help      : .\enable-workload-mtls.ps1 --help   (or enable-workload-mtls.bat /?)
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
  enable-workload-mtls  (version 1.0.0, category 23-mtls)

PURPOSE
  Set the mutual TLS mode of one workload, optionally with a different mode
  for single ports.

SIMPLE EXPLANATION
  mTLS is like two employees who both show their staff badges before they
  hand anything over, and then speak in a code nobody else understands. This
  script switches a feature on for the mTLS settings.

WHEN TO USE
  - You are ready to start using the feature.

USAGE
  Linux/macOS   ./enable-workload-mtls.sh --app VALUE [OPTIONS]
  Windows       enable-workload-mtls.bat --app VALUE [OPTIONS]
  PowerShell    .\enable-workload-mtls.ps1 --app VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --app VALUE           Workload, by its label app.kubernetes.io/name

OPTIONAL ARGUMENTS
  --mode VALUE          Mode for the workload [default: STRICT]
  --port-mode VALUE     Exception for one port as PORT=MODE, for example
                        8081=PERMISSIVE (repeatable)
  --name VALUE          Name of the PeerAuthentication (default: the
                        workload name)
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
    ./enable-workload-mtls.sh --namespace demo --app java-api-server --mode STRICT --dry-run
    ./enable-workload-mtls.sh --namespace demo --app java-mtls-server --mode STRICT --port-mode 8443=DISABLE
  Windows
    enable-workload-mtls.bat --namespace demo --app java-api-server --mode STRICT --dry-run
    enable-workload-mtls.bat --namespace demo --app java-mtls-server --mode STRICT --port-mode 8443=DISABLE

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: PeerAuthentication>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Every exception is a hole in the fence: keep them few, name them clearly
  and write down why each exists.
  Typical exceptions: a port where the application does its OWN TLS
  (java-mtls-server 8443), and Keycloak's HTTP port for istiod's key
  download (allow-keycloak-jwks).
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch peerauthentication

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  enable-namespace-mtls, get-peer-authentication, allow-keycloak-jwks,
  verify-mtls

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
Initialize-Tk @{ Name = 'enable-workload-mtls'; Purpose = 'Set the mutual TLS mode of one workload, optionally with a different mode for single ports.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'app' 'value' '' 'k8sname' 1 'Workload, by its label app.kubernetes.io/name'
Add-TkArg 'mode' 'value' 'STRICT' 'enum:STRICT,PERMISSIVE,DISABLE' 0 'Mode for the workload'
Add-TkArg 'port-mode' 'multi' '' 'kv' 0 'Exception for one port as PORT=MODE, for example 8081=PERMISSIVE (repeatable)'
Add-TkArg 'name' 'value' '' 'k8sname' 0 'Name of the PeerAuthentication (default: the workload name)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_pa_workload = (@'
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector:
    matchLabels:
      app.kubernetes.io/name: %{app}
  mtls:
    mode: %{mode}
  portLevelMtls: #?port-mode
    %{k|q}: {mode: %{v}} #*port-mode
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['name']) { $Opt['name'] = "$($Opt['app'])" }
    foreach ($i in (Get-TkItems $Opt['port-mode'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        if (("$($iv)" -cne 'STRICT') -and ("$($iv)" -cne 'PERMISSIVE') -and ("$($iv)" -cne 'DISABLE')) {
            Invoke-TkFail @('2', "--port-mode $($i): the mode must be STRICT, PERMISSIVE or DISABLE.")
        }
    }
    Invoke-TkApply @($Tpl_pa_workload)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Workload $($Opt['app']): mode $($Opt['mode']). A workload-level policy overrides the namespace-level one.")
    }
}

Start-Tk { Invoke-Main }
