# =============================================================================
# test-authorization-policy.ps1 - Send one request from a test pod to a Service and compare the HTTP status with what the policies should produce.
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : read-only
# Help      : .\test-authorization-policy.ps1 --help   (or test-authorization-policy.bat /?)
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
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
  test-authorization-policy  (version 1.0.0, category 22-istio-security)

PURPOSE
  Send one request from a test pod to a Service and compare the HTTP status
  with what the policies should produce.

SIMPLE EXPLANATION
  This is a test visitor: someone you send to a door on purpose to see
  whether the guard lets them in. Send one who should get in and one who
  should not - a lock is only proven by the visitor it stops.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-authorization-policy.sh --service VALUE --expect-status VALUE [OPTIONS]
  Windows       test-authorization-policy.bat --service VALUE --expect-status VALUE [OPTIONS]
  PowerShell    .\test-authorization-policy.ps1 --service VALUE --expect-status VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to call
  --expect-status VALUE Expected result: an HTTP status such as 200, 401 or
                        403; 000 means 'no HTTP answer' (connection refused
                        or reset)

OPTIONAL ARGUMENTS
  --target-namespace VALUE
                        Namespace of the Service (default: the namespace of
                        the test pod)
  --port VALUE          Service port [default: 8080]
  --path VALUE          Path to request [default: /]
  --method VALUE        HTTP method [default: GET]
  --token-file VALUE    File with a bearer token to send (see
                        get-access-token); never pass tokens as arguments
  --from-pod VALUE      Pod that sends the test request
                        (deploy-mesh-test-pod or deploy-nonmesh-test-pod)
                        [default: tk-mesh-test]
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
    ./test-authorization-policy.sh --namespace demo --service java-api-server --path /api/hello --expect-status 200
    ./test-authorization-policy.sh --namespace demo --service java-api-server --path /api/profile --expect-status 403
    ./test-authorization-policy.sh --namespace demo --service java-api-server --path /api/profile --token-file ./output/user1.token --expect-status 200
    ./test-authorization-policy.sh --namespace demo --from-pod tk-nonmesh-test --service java-api-server --path /api/hello --expect-status 000
  Windows
    test-authorization-policy.bat --namespace demo --service java-api-server --path /api/hello --expect-status 200
    test-authorization-policy.bat --namespace demo --service java-api-server --path /api/profile --expect-status 403
    test-authorization-policy.bat --namespace demo --service java-api-server --path /api/profile --token-file .\output/user1.token --expect-status 200
    test-authorization-policy.bat --namespace demo --from-pod tk-nonmesh-test --service java-api-server --path /api/hello --expect-status 000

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
  The identity of the caller is the service account of the test pod (default
  in its namespace). Use --from-pod with another pod to test another
  identity.
  The token travels to the pod on standard input, not on a command line, and
  is never printed.
  A passing 200 does not prove mutual TLS. verify-mtls looks at the
  connection itself.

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
  deploy-mesh-test-pod, deploy-nonmesh-test-pod, get-access-token,
  check-authorization-policies, test-jwt-authentication, verify-mtls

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
  docs/17-Istio-Security.md
  https://istio.io/latest/docs/concepts/security/
  https://istio.io/latest/docs/reference/config/security/request_authentication/
  https://istio.io/latest/docs/reference/config/security/authorization-policy/
  https://istio.io/latest/docs/tasks/security/authorization/authz-jwt/
============================================================
'@
Initialize-Tk @{ Name = 'test-authorization-policy'; Purpose = 'Send one request from a test pod to a Service and compare the HTTP status with what the policies should produce.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service to call'
Add-TkArg 'target-namespace' 'value' '' 'label' 0 'Namespace of the Service (default: the namespace of the test pod)'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Service port'
Add-TkArg 'path' 'value' '/' 'path-abs' 0 'Path to request'
Add-TkArg 'method' 'value' 'GET' 'enum:GET,HEAD,POST,PUT,PATCH,DELETE,OPTIONS' 0 'HTTP method'
Add-TkArg 'token-file' 'value' '' 'file' 0 'File with a bearer token to send (see get-access-token); never pass tokens as arguments'
Add-TkArg 'expect-status' 'value' '' 'str' 1 'Expected result: an HTTP status such as 200, 401 or 403; 000 means ''no HTTP answer'' (connection refused or reset)'
Add-TkArg 'from-pod' 'value' 'tk-mesh-test' 'k8sname' 0 'Pod that sends the test request (deploy-mesh-test-pod or deploy-nonmesh-test-pod)'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait for an answer'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['target-namespace']) { $Opt['target-namespace'] = "$(Get-TkVal 'NS')" }
    $Opt['url'] = "http://$($Opt['service']).$($Opt['target-namespace']).svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])$($Opt['path'])"
    Invoke-TkReport @('Authorization policy test')
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $(Get-TkVal 'NS')")
    Invoke-TkField @('Request', "$($Opt['method']) $($Opt['url'])")
    if ($Opt['token-file']) {
        Invoke-TkField @('Token', "sent (from $($Opt['token-file']))")
    } else {
        Invoke-TkField @('Token', 'none')
    }
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-mesh-test-pod (inside the mesh) or deploy-nonmesh-test-pod (outside).', 'deploy-mesh-test-pod deploy-nonmesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @("The answer is $($Opt['expect-status'])", 'eq', "$($Opt['expect-status'])", '15', 'The status differs from what you expect. 403 ''RBAC: access denied'' = refused by an AuthorizationPolicy; 401 = the token was rejected by RequestAuthentication; 000 = no HTTP answer (mutual TLS refused the connection, or nothing listens); 503 = no healthy backend.', 'check-authorization-policies get-authorization-policies diagnose-403 diagnose-mtls', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['method'])", "$($Opt['url'])", "$($Opt['token-file'])", "$($Opt['max-time'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
