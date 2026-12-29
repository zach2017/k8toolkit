# =============================================================================
# test-java-api.ps1 - Test java-api-server from inside the cluster - public greeting, refusal without a token and (optionally) calls with a real token.
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : read-only
# Help      : .\test-java-api.ps1 --help   (or test-java-api.bat /?)
#
# Generated from registry/30-java-deploy.yaml by tools/generate.py.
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
  test-java-api  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Test java-api-server from inside the cluster - public greeting, refusal
  without a token and (optionally) calls with a real token.

SIMPLE EXPLANATION
  A new security guard is tested before the store opens: a colleague walks
  up without a badge (must be stopped), asks for a door that does not exist
  (must be stopped too) and then shows a real badge (must be let in - but
  only through the doors the badge allows).

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-java-api.sh [OPTIONS]
  Windows       test-java-api.bat [OPTIONS]
  PowerShell    .\test-java-api.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --service VALUE       Service of the API [default: java-api-server]
  --port VALUE          Service port [default: 8080]
  --token-file VALUE    File with an access token (get-access-token) for the
                        positive tests
  --expect-products VALUE
                        Expected status of GET /api/products WITH the token
                        (403 when the token has none of the roles viewer,
                        user, developer, admin, service-reader) [default:
                        200]
  --expect-admin VALUE  Expected status of GET /api/admin/status WITH the
                        token (200 only for the role admin) [default: 403]
  --from-pod VALUE      Test pod to call from (deploy-curl-test-pod; inside
                        a mesh: deploy-mesh-test-pod and --from-pod
                        tk-mesh-test) [default: profile TEST_POD_NAME]
  --max-time VALUE      Seconds to wait for an answer [default: 10]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./test-java-api.sh --namespace demo
    ./test-java-api.sh --namespace demo --token-file ./output/service.token
    ./test-java-api.sh --namespace demo --token-file ./output/admin.token --expect-admin 200
    ./test-java-api.sh --namespace demo --from-pod tk-mesh-test --output json
  Windows
    test-java-api.bat --namespace demo
    test-java-api.bat --namespace demo --token-file .\output/service.token
    test-java-api.bat --namespace demo --token-file .\output/admin.token --expect-admin 200
    test-java-api.bat --namespace demo --from-pod tk-mesh-test --output json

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
  The request is sent from a test pod inside the cluster, so it works
  without a route at the gateway. With STRICT mutual TLS use a test pod with
  a sidecar (deploy-mesh-test-pod, --from-pod tk-mesh-test).
  Without a token the application answers 401; when an Istio
  AuthorizationPolicy requires a token the sidecar answers 403 before the
  request reaches the application. Both are correct refusals.
  The token is sent on standard input of the test pod's curl and never
  appears in a command line or in the output. Tokens expire after a few
  minutes.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-access-token, test-api-authentication, test-api-authorization,
  test-role-access, test-jwt-authentication, get-java-application-status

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
  docs/23-Java25-Spring-Boot.md
  https://helm.sh/docs/helm/helm_upgrade/
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://docs.spring.io/spring-boot/reference/actuator/endpoints.html
============================================================
'@
Initialize-Tk @{ Name = 'test-java-api'; Purpose = 'Test java-api-server from inside the cluster - public greeting, refusal without a token and (optionally) calls with a real token.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' 'java-api-server' 'k8sname' 0 'Service of the API'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Service port'
Add-TkArg 'token-file' 'value' '' 'file' 0 'File with an access token (get-access-token) for the positive tests'
Add-TkArg 'expect-products' 'value' '200' 'enum:200,403' 0 'Expected status of GET /api/products WITH the token (403 when the token has none of the roles viewer, user, developer, admin, service-reader)'
Add-TkArg 'expect-admin' 'value' '403' 'enum:200,403' 0 'Expected status of GET /api/admin/status WITH the token (200 only for the role admin)'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod to call from (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait for an answer'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['base'] = "http://$($Opt['service']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])"
    Invoke-TkReport @('Java API test')
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $(Get-TkVal 'NS')")
    Invoke-TkField @('API', "$($Opt['base'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('GET /api/hello is public (200)', 'eq', '200', '15', '000 = the API did not answer (not deployed, wrong name, or blocked by a policy). 403 = an Istio AuthorizationPolicy does not list /api/hello as public. 401 = a made-up Authorization header was sent.', 'get-java-application-status diagnose-service get-authorization-policies', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/hello", '', "$($Opt['max-time'])")
    Invoke-TkCheck @('GET /api/products without a token is refused (401 or 403)', 'match', '^(401|403)$', '15', 'The API answered a request without a token. 200 would mean the products are public: the security configuration of the application is not active.', 'get-java-application-logs get-request-authentication', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/products", '', "$($Opt['max-time'])")
    Invoke-TkCheck @('An address that does not exist is not revealed (401 or 403)', 'match', '^(401|403)$', '15', 'Unknown addresses should be refused like protected ones.', '', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/does-not-exist", '', "$($Opt['max-time'])")
    if ($Opt['token-file']) {
        Invoke-TkCheck @('GET /api/security/identity with the token (200)', 'eq', '200', '15', '401 = the token is not valid for this API: wrong issuer, wrong audience (must contain java-api-server), expired, or the API cannot fetch Keycloak''s keys. Tokens live only a few minutes: fetch a fresh one.', 'decode-jwt check-oidc-issuer check-oidc-audience check-jwks diagnose-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/security/identity", "$($Opt['token-file'])", "$($Opt['max-time'])")
        Invoke-TkCheck @("GET /api/products with the token ($($Opt['expect-products']))", 'eq', "$($Opt['expect-products'])", '15', '200 needs one of the roles viewer, user, developer, admin or service-reader in the token. 403 means the token is valid but carries none of them.', 'decode-jwt get-keycloak-user', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/products", "$($Opt['token-file'])", "$($Opt['max-time'])")
        Invoke-TkCheck @("GET /api/admin/status with the token ($($Opt['expect-admin']))", 'eq', "$($Opt['expect-admin'])", '15', 'Only the role admin may read the administration status.', 'decode-jwt test-role-access', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/admin/status", "$($Opt['token-file'])", "$($Opt['max-time'])")
    } else {
        Invoke-TkSkip @('Calls with a token', 'no --token-file given (get one with get-access-token)')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
