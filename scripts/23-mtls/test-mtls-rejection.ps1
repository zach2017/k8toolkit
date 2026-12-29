# =============================================================================
# test-mtls-rejection.ps1 - Negative test: a plain-text caller OUTSIDE the mesh must be refused by a STRICT workload.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : .\test-mtls-rejection.ps1 --help   (or test-mtls-rejection.bat /?)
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
  test-mtls-rejection  (version 1.0.0, category 23-mtls)

PURPOSE
  Negative test: a plain-text caller OUTSIDE the mesh must be refused by a
  STRICT workload.

SIMPLE EXPLANATION
  To prove that a lock works you must try the door WITHOUT a key. This test
  sends a visitor with no badge; the test passes when the visitor is turned
  away.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-mtls-rejection.sh --service VALUE [OPTIONS]
  Windows       test-mtls-rejection.bat --service VALUE [OPTIONS]
  PowerShell    .\test-mtls-rejection.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to call

OPTIONAL ARGUMENTS
  --target-namespace VALUE
                        Namespace of the Service (default: the namespace of
                        the test pod)
  --port VALUE          Service port [default: 8080]
  --path VALUE          Path to request [default: /]
  --from-pod VALUE      Test pod WITHOUT a sidecar (deploy-nonmesh-test-pod)
                        [default: tk-nonmesh-test]
  --max-time VALUE      Seconds to wait for an answer [default: 10]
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
    ./test-mtls-rejection.sh --namespace demo --service java-api-server --path /api/hello
  Windows
    test-mtls-rejection.bat --namespace demo --service java-api-server --path /api/hello

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  'No HTTP answer' is what a refused TLS handshake looks like to a plain
  HTTP client: the connection is reset before any HTTP is spoken.
  Run it together with test-mtls-success: one must work and the other must
  fail. Only both together are evidence.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod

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

RELATED SCRIPTS
  test-mtls-success, verify-mtls, deploy-nonmesh-test-pod, get-mtls-status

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
Initialize-Tk @{ Name = 'test-mtls-rejection'; Purpose = 'Negative test: a plain-text caller OUTSIDE the mesh must be refused by a STRICT workload.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service to call'
Add-TkArg 'target-namespace' 'value' '' 'label' 0 'Namespace of the Service (default: the namespace of the test pod)'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Service port'
Add-TkArg 'path' 'value' '/' 'path-abs' 0 'Path to request'
Add-TkArg 'from-pod' 'value' 'tk-nonmesh-test' 'k8sname' 0 'Test pod WITHOUT a sidecar (deploy-nonmesh-test-pod)'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait for an answer'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_pod_ready = (@'
{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['target-namespace']) { $Opt['target-namespace'] = "$(Get-TkVal 'NS')" }
    $Opt['url'] = "http://$($Opt['service']).$($Opt['target-namespace']).svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])$($Opt['path'])"
    Invoke-TkReport @('Mutual TLS negative test')
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $(Get-TkVal 'NS') (outside the mesh, plain text)")
    Invoke-TkField @('Request', "GET $($Opt['url'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-nonmesh-test-pod.', 'deploy-nonmesh-test-pod', 'tpl', $Tpl_pod_ready, 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('The test pod has NO sidecar', 'empty', '', '8', 'The test pod has an istio-proxy container: it is a mesh caller and cannot play the outsider.', 'deploy-nonmesh-test-pod', 'tpl', '{{range .spec.containers}}{{if eq .name "istio-proxy"}}yes{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}yes{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('The plain-text call gets NO HTTP answer (connection refused or reset)', 'eq', '000', '15', 'The Service ANSWERED a plain-text caller. The workload is not STRICT (PERMISSIVE or DISABLE), has a port-level exception, or has no sidecar.', 'get-mtls-status enable-mtls-strict get-peer-authentication verify-sidecars', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['url'])", '', "$($Opt['max-time'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
