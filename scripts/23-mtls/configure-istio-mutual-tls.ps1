# =============================================================================
# configure-istio-mutual-tls.ps1 - Tell callers to always use mesh mutual TLS for a host with a DestinationRule (tls.mode ISTIO_MUTUAL).
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : CHANGE (modifies resources)
# Help      : .\configure-istio-mutual-tls.ps1 --help   (or configure-istio-mutual-tls.bat /?)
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
  configure-istio-mutual-tls  (version 1.0.0, category 23-mtls)

PURPOSE
  Tell callers to always use mesh mutual TLS for a host with a
  DestinationRule (tls.mode ISTIO_MUTUAL).

SIMPLE EXPLANATION
  mTLS is like two employees who both show their staff badges before they
  hand anything over, and then speak in a code nobody else understands. This
  script sets up the mTLS settings so the parts of the platform work
  together.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-istio-mutual-tls.sh --host VALUE [OPTIONS]
  Windows       configure-istio-mutual-tls.bat --host VALUE [OPTIONS]
  PowerShell    .\configure-istio-mutual-tls.ps1 --host VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --host VALUE          Destination host, for example java-api-server or
                        *.demo.svc.cluster.local

OPTIONAL ARGUMENTS
  --name VALUE          Name of the DestinationRule (default: mtls-HOST for
                        plain names)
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
    ./configure-istio-mutual-tls.sh --namespace demo --host java-api-server --dry-run
    ./configure-istio-mutual-tls.sh --namespace demo --host '*.demo.svc.cluster.local' --name mtls-demo-namespace
  Windows
    configure-istio-mutual-tls.bat --namespace demo --host java-api-server --dry-run
    configure-istio-mutual-tls.bat --namespace demo --host '*.demo.svc.cluster.local' --name mtls-demo-namespace

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: DestinationRule>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Usually NOT needed: with automatic mutual TLS, sidecars already use mutual
  TLS for every destination that has a sidecar. Set it to make the intent
  explicit, or when automatic mutual TLS is switched off in the mesh.
  A DestinationRule replaces the caller's settings for the host. If another
  rule for the same host exists (subsets, connection pool), add the TLS mode
  THERE instead: two rules for one host compete.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch destinationrule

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
  get-destination-rule-tls, enable-mtls-strict, create-destination-rule,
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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
'@
Initialize-Tk @{ Name = 'configure-istio-mutual-tls'; Purpose = 'Tell callers to always use mesh mutual TLS for a host with a DestinationRule (tls.mode ISTIO_MUTUAL).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'host' 'value' '' 'str' 1 'Destination host, for example java-api-server or *.demo.svc.cluster.local'
Add-TkArg 'name' 'value' '' 'k8sname' 0 'Name of the DestinationRule (default: mtls-HOST for plain names)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_dr_mtls = (@'
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  host: %{host|q}
  trafficPolicy:
    tls:
      mode: ISTIO_MUTUAL
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['name']) {
        if ($global:TkOpt['host'] -cnotmatch '^[a-z0-9.-]+$') { Stop-Tk 2 "Give --name: a rule name cannot be derived from the host '$($global:TkOpt['host'])'." }; $global:TkOpt['name'] = 'mtls-' + (([string]$global:TkOpt['host']) -split '\.')[0]
    }
    Invoke-TkApply @($Tpl_dr_mtls)
}

Start-Tk { Invoke-Main }
