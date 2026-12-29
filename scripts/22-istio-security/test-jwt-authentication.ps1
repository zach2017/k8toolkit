# =============================================================================
# test-jwt-authentication.ps1 - Test token checking on a Service with three requests - no token, a forged token and (optionally) a real token.
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : read-only
# Help      : .\test-jwt-authentication.ps1 --help   (or test-jwt-authentication.bat /?)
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
  test-jwt-authentication  (version 1.0.0, category 22-istio-security)

PURPOSE
  Test token checking on a Service with three requests - no token, a forged
  token and (optionally) a real token.

SIMPLE EXPLANATION
  An AuthorizationPolicy is like the rule sheet at a staff door: which badge
  may do what in this department. This script runs a controlled experiment
  against the authorization policies and reports whether the result matches
  what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-jwt-authentication.sh --service VALUE [OPTIONS]
  Windows       test-jwt-authentication.bat --service VALUE [OPTIONS]
  PowerShell    .\test-jwt-authentication.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to call

OPTIONAL ARGUMENTS
  --target-namespace VALUE
                        Namespace of the Service (default: the namespace of
                        the test pod)
  --port VALUE          Service port [default: 8080]
  --path VALUE          Path that needs a token [default: /]
  --token-file VALUE    File with a real bearer token (see get-access-token)
                        for the positive test
  --expect-no-token VALUE
                        Expected status WITHOUT a token: 403 when a policy
                        requires a token, 200 when tokens are only checked
                        [default: 403]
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
    ./test-jwt-authentication.sh --namespace demo --service java-api-server --path /api/profile
    ./test-jwt-authentication.sh --namespace demo --service java-api-server --path /api/profile --token-file ./output/user1.token
    ./test-jwt-authentication.sh --namespace demo --service java-api-server --path /api/hello --expect-no-token 200
  Windows
    test-jwt-authentication.bat --namespace demo --service java-api-server --path /api/profile
    test-jwt-authentication.bat --namespace demo --service java-api-server --path /api/profile --token-file .\output/user1.token
    test-jwt-authentication.bat --namespace demo --service java-api-server --path /api/hello --expect-no-token 200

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
  The forged token is the fixed text 'this.is-not.a-valid-token'; it is not
  a secret.
  The real token is sent on standard input and never printed. Tokens expire
  after a few minutes: get a fresh one right before the test.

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
  get-access-token, create-request-authentication, allow-jwt-principal,
  test-authorization-policy, diagnose-jwt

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
Initialize-Tk @{ Name = 'test-jwt-authentication'; Purpose = 'Test token checking on a Service with three requests - no token, a forged token and (optionally) a real token.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service to call'
Add-TkArg 'target-namespace' 'value' '' 'label' 0 'Namespace of the Service (default: the namespace of the test pod)'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Service port'
Add-TkArg 'path' 'value' '/' 'path-abs' 0 'Path that needs a token'
Add-TkArg 'token-file' 'value' '' 'file' 0 'File with a real bearer token (see get-access-token) for the positive test'
Add-TkArg 'expect-no-token' 'value' '403' 'enum:200,401,403' 0 'Expected status WITHOUT a token: 403 when a policy requires a token, 200 when tokens are only checked'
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

$Tpl_bad_token = (@'
this.is-not.a-valid-token
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['target-namespace']) { $Opt['target-namespace'] = "$(Get-TkVal 'NS')" }
    $Opt['url'] = "http://$($Opt['service']).$($Opt['target-namespace']).svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])$($Opt['path'])"
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/forged.token", $Tpl_bad_token)
    Invoke-TkReport @('JWT authentication test')
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $(Get-TkVal 'NS')")
    Invoke-TkField @('Request', "GET $($Opt['url'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-mesh-test-pod.', 'deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @("Without a token the answer is $($Opt['expect-no-token'])", 'eq', "$($Opt['expect-no-token'])", '15', 'Unexpected status without a token. 200 means nothing REQUIRES a token here (RequestAuthentication alone does not); 403 means an AuthorizationPolicy requires one.', 'get-authorization-policies allow-jwt-principal', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['url'])", '', "$($Opt['max-time'])")
    Invoke-TkCheck @('A forged token is refused with 401', 'eq', '401', '15', 'A made-up token was not refused. No RequestAuthentication covers this workload, so tokens are not checked by the mesh at all.', 'get-request-authentication create-request-authentication', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['url'])", "$(Get-TkVal 'TMP')/forged.token", "$($Opt['max-time'])")
    if ($Opt['token-file']) {
        Invoke-TkCheck @('A real token is accepted (not 401, not 403)', 'match', '^(2|3)[0-9][0-9]$', '15', 'The real token was refused. 401: wrong issuer, wrong audience, expired, or istiod cannot fetch the keys. 403: the token is valid but lacks what a policy asks for (role, path).', 'check-oidc-issuer check-jwks decode-jwt diagnose-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['url'])", "$($Opt['token-file'])", "$($Opt['max-time'])")
    } else {
        Invoke-TkSkip @('A real token is accepted', 'no --token-file given (get one with get-access-token)')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
