# =============================================================================
# test-service-account-access.ps1 - Test what a program may and may not do - the service account reads products, but neither stock nor administration data.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-service-account-access.ps1 --help   (or test-service-account-access.bat /?)
#
# Generated from registry/31-sso.yaml by tools/generate.py.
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
  test-service-account-access  (version 1.0.0, category 31-sso)

PURPOSE
  Test what a program may and may not do - the service account reads
  products, but neither stock nor administration data.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  runs a controlled experiment against the sign-on flows and reports whether
  the result matches what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-service-account-access.sh [OPTIONS]
  Windows       test-service-account-access.bat [OPTIONS]
  PowerShell    .\test-service-account-access.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --client VALUE        Client (service account) [default:
                        java-service-client]
  --api VALUE           Service of the API [default: java-api-server]
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --from-pod VALUE      Test pod that sends the requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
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
    ./test-service-account-access.sh --namespace demo
    ./test-service-account-access.sh --namespace demo --output json
  Windows
    test-service-account-access.bat --namespace demo
    test-service-account-access.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl get deployment <client> -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Requests are sent with curl from a test pod inside the cluster
  (deploy-curl-test-pod). With STRICT mutual TLS use a pod with a sidecar:
  deploy-mesh-test-pod and --from-pod tk-mesh-test.
  Passwords and client secrets are read from Kubernetes Secrets and sent on
  standard input; they never appear on a command line, in a log or in the
  output.
  Least privilege: a program gets exactly the roles it needs. The service
  account of the demonstration has service-reader only.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod
  get, list deployment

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
  test-client-credentials, test-role-access, test-api-authorization,
  deploy-java-service-client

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
  docs/22-Single-Sign-On.md
  https://www.keycloak.org/securing-apps/oidc-layers
  https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html
  https://istio.io/latest/docs/tasks/security/authorization/authz-custom/
  https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview
============================================================
'@
Initialize-Tk @{ Name = 'test-service-account-access'; Purpose = 'Test what a program may and may not do - the service account reads products, but neither stock nor administration data.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'client' 'value' 'java-service-client' 'name' 0 'Client (service account)'
Add-TkArg 'api' 'value' 'java-api-server' 'k8sname' 0 'Service of the API'
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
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
    $Opt['base'] = "http://$($Opt['api']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080"
    $Opt['app'] = "http://$($Opt['client']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080"
    Invoke-TkReport @('Service account access test')
    Invoke-TkField @('Client', "$($Opt['client'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('Keycloak issues an access token for the client', 'ok', '', '10', 'No token. Run test-client-credentials for the details.', 'test-client-credentials', 'fn', 'tk_token_client_to', "$(Get-TkVal 'TMP')/sa.token", "$($Opt['realm'])", "$($Opt['client'])", "$(Get-TkVal 'NS')", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])")
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/sa.token", 'iss'))) {
        Invoke-TkCheck @('It may read products (200)', 'eq', '200', '15', 'The service account should have the role service-reader.', 'describe-keycloak-client decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/products", "$(Get-TkVal 'TMP')/sa.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('It may NOT read the stock (403)', 'eq', '403', '15', '200 means the service account has more rights than intended (role user or developer).', 'describe-keycloak-client decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/inventory", "$(Get-TkVal 'TMP')/sa.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('It may NOT read administration data (403)', 'eq', '403', '15', '200 means the service account has the role admin. Remove it.', 'describe-keycloak-client decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/admin/status", "$(Get-TkVal 'TMP')/sa.token", "$($Opt['max-time'])")
    } else {
        Invoke-TkSkip @('API calls with the token', 'no token was issued')
    }
    if ((Test-TkOk @('kn', 'get', 'deployment', "$($Opt['client'])", '-o', 'name'))) {
        Invoke-TkCheck @("The application $($Opt['client']) reaches the API with its own token (200)", 'eq', '200', '15', '502 = Keycloak or the API refused, 504 = no answer. Call /call/products yourself or read the logs for the report.', 'get-java-application-logs get-java-application-status', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['app'])/call/products", '', '30')
        Invoke-TkCheck @('The application is refused where it has no right (reported as 502)', 'eq', '502', '15', '200 means the API allowed a call the service account should not be able to make.', 'get-java-application-logs', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['app'])/call/inventory", '', '30')
    } else {
        Invoke-TkSkip @("Application $($Opt['client'])", 'not deployed in this namespace (deploy-java-service-client)')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
