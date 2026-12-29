# =============================================================================
# get-spiffe-identity.ps1 - Read the mesh identity (SPIFFE ID) of one pod from the certificate its sidecar actually holds.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : .\get-spiffe-identity.ps1 --help   (or get-spiffe-identity.bat /?)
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
  get-spiffe-identity  (version 1.0.0, category 23-mtls)

PURPOSE
  Read the mesh identity (SPIFFE ID) of one pod from the certificate its
  sidecar actually holds.

SIMPLE EXPLANATION
  mTLS is like two employees who both show their staff badges before they
  hand anything over, and then speak in a code nobody else understands. This
  script reads the current mTLS settings and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current mTLS settings.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-spiffe-identity.sh --pod VALUE [OPTIONS]
  Windows       get-spiffe-identity.bat --pod VALUE [OPTIONS]
  PowerShell    .\get-spiffe-identity.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./get-spiffe-identity.sh --namespace demo --pod java-api-server-7c9d8b6f5-abcde
  Windows
    get-spiffe-identity.bat --namespace demo --pod java-api-server-7c9d8b6f5-abcde

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The certificate is asked from the proxy itself (pilot-agent request GET
  certs inside the istio-proxy container). Only public parts are read; the
  private key never leaves the proxy.
  Needs the permission to exec into the pod.

REQUIRED DEPENDENCIES
  jq, kubectl
  jq is needed by the Bash version only; PowerShell reads JSON natively.

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): jq, kubectl not found on PATH.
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

RELATED SCRIPTS
  get-workload-identity, get-proxy-certificates, get-istio-certificates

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
Initialize-Tk @{ Name = 'get-spiffe-identity'; Purpose = 'Read the mesh identity (SPIFFE ID) of one pod from the certificate its sidecar actually holds.'; Deps = 'jq kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Workload identity')
    Invoke-TkField @('Pod', "$($Opt['pod'])")
    Invoke-TkShow @('Service account', 'tpl', '{{or .spec.serviceAccountName "default"}}', 'pod', "$($Opt['pod'])")
    Invoke-TkCheck @('The sidecar holds a workload certificate', 'nonempty', '', '15', 'No certificate was returned. The pod has no sidecar, or the sidecar has not received its certificate from istiod yet.', 'verify-sidecars get-istio-proxy-status', 'grep', '^workload', 'fn', 'tk_proxy_certs', "$(Get-TkVal 'NS')", "$($Opt['pod'])")
    Invoke-TkShow @('Identity in the certificate (SPIFFE ID)', 'first', '1', 'grep', '^workload', 'fn', 'tk_proxy_certs', "$(Get-TkVal 'NS')", "$($Opt['pod'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
