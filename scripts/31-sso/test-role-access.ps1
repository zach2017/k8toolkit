# =============================================================================
# test-role-access.ps1 - Test the whole role table - sign in as admin, developer, user1 and viewer and compare what each may read with the design.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-role-access.ps1 --help   (or test-role-access.bat /?)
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
  test-role-access  (version 1.0.0, category 31-sso)

PURPOSE
  Test the whole role table - sign in as admin, developer, user1 and viewer
  and compare what each may read with the design.

SIMPLE EXPLANATION
  Four students with four different passes try the same three doors: the
  classroom, the store room and the staff room. The list on the wall says
  who may enter where. This test checks every door for every pass against
  that list.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-role-access.sh [OPTIONS]
  Windows       test-role-access.bat [OPTIONS]
  PowerShell    .\test-role-access.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./test-role-access.sh --namespace demo
    ./test-role-access.sh --namespace demo --from-pod tk-mesh-test
    ./test-role-access.sh --namespace demo --output html --output-file ./reports/role-access.html
  Windows
    test-role-access.bat --namespace demo
    test-role-access.bat --namespace demo --from-pod tk-mesh-test
    test-role-access.bat --namespace demo --output html --output-file .\reports/role-access.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl get deployment java-admin -o name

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
  Users are signed in with the Authorization Code flow with PKCE, exactly
  like a browser does. The password grant ('direct access grants') stays
  switched off.
  Tokens are short-lived (a few minutes by default). They are kept in
  private temporary files and deleted when the script ends.
  Expected table: products - everybody; stock - user, developer, admin;
  administration - admin only.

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
  test-api-authorization, test-sso-login, test-service-account-access,
  get-keycloak-user, diagnose-403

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
Initialize-Tk @{ Name = 'test-role-access'; Purpose = 'Test the whole role table - sign in as admin, developer, user1 and viewer and compare what each may read with the design.'; Deps = 'kubectl' } $TkHelp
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
    $Opt['api'] = "http://java-api-server.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080"
    Invoke-TkReport @('Role-based access test')
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('viewer signs in', 'ok', '', '10', 'The sign-in did not complete.', 'test-oidc-login', 'fn', 'tk_token_user_to', "$(Get-TkVal 'TMP')/viewer.token", "$($Opt['realm'])", 'java-web-client', "$(Get-TkVal 'NS')", 'viewer', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'access')
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/viewer.token", 'iss'))) {
        Invoke-TkCheck @('viewer: products 200', 'eq', '200', '15', 'The role viewer may read products.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/products", "$(Get-TkVal 'TMP')/viewer.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('viewer: stock 403', 'eq', '403', '15', 'The role viewer may NOT read the stock.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/inventory", "$(Get-TkVal 'TMP')/viewer.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('viewer: administration 403', 'eq', '403', '15', 'Only admin may read administration data.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/admin/status", "$(Get-TkVal 'TMP')/viewer.token", "$($Opt['max-time'])")
    }
    Invoke-TkCheck @('user1 signs in', 'ok', '', '10', 'The sign-in did not complete.', 'test-oidc-login', 'fn', 'tk_token_user_to', "$(Get-TkVal 'TMP')/user1.token", "$($Opt['realm'])", 'java-web-client', "$(Get-TkVal 'NS')", 'user1', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'access')
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/user1.token", 'iss'))) {
        Invoke-TkCheck @('user1: products 200', 'eq', '200', '15', 'The role user may read products.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/products", "$(Get-TkVal 'TMP')/user1.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('user1: stock 200', 'eq', '200', '15', 'The role user may read the stock.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/inventory", "$(Get-TkVal 'TMP')/user1.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('user1: administration 403', 'eq', '403', '15', 'Only admin may read administration data.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/admin/status", "$(Get-TkVal 'TMP')/user1.token", "$($Opt['max-time'])")
    }
    Invoke-TkCheck @('developer signs in', 'ok', '', '10', 'The sign-in did not complete.', 'test-oidc-login', 'fn', 'tk_token_user_to', "$(Get-TkVal 'TMP')/developer.token", "$($Opt['realm'])", 'java-web-client', "$(Get-TkVal 'NS')", 'developer', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'access')
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/developer.token", 'iss'))) {
        Invoke-TkCheck @('developer: products 200', 'eq', '200', '15', 'The role developer may read products.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/products", "$(Get-TkVal 'TMP')/developer.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('developer: stock 200', 'eq', '200', '15', 'The role developer may read the stock.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/inventory", "$(Get-TkVal 'TMP')/developer.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('developer: administration 403', 'eq', '403', '15', 'Only admin may read administration data.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/admin/status", "$(Get-TkVal 'TMP')/developer.token", "$($Opt['max-time'])")
    }
    Invoke-TkCheck @('admin signs in', 'ok', '', '10', 'The sign-in did not complete.', 'test-oidc-login', 'fn', 'tk_token_user_to', "$(Get-TkVal 'TMP')/admin.token", "$($Opt['realm'])", 'java-web-client', "$(Get-TkVal 'NS')", 'admin', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'access')
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/admin.token", 'iss'))) {
        Invoke-TkCheck @('admin: products 200', 'eq', '200', '15', 'The administrator may read products (explicit mapping in the API).', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/products", "$(Get-TkVal 'TMP')/admin.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('admin: stock 200', 'eq', '200', '15', 'The administrator may read the stock.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/inventory", "$(Get-TkVal 'TMP')/admin.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('admin: administration 200', 'eq', '200', '15', 'The administrator may read administration data.', 'decode-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/admin/status", "$(Get-TkVal 'TMP')/admin.token", "$($Opt['max-time'])")
    }
    if ((Test-TkOk @('kn', 'get', 'deployment', 'java-admin', '-o', 'name'))) {
        Invoke-TkCheck @('java-admin sends visitors without a session to the sign-in', 'match', '^30[0-9] ', '15', 'The administration application showed a protected page without a session.', 'get-java-application-status', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "http://java-admin.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080/dashboard", "$($Opt['max-time'])")
    } else {
        Invoke-TkSkip @('java-admin', 'not deployed in this namespace')
    }
    Invoke-TkInfoline @('Writing is not tested here (it would change data): developer may create and update products, only admin may delete. The unit tests of java-api-server cover those rules (test-java-project --name java-api-server).')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
