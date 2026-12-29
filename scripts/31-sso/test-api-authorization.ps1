# =============================================================================
# test-api-authorization.ps1 - Test that the API gives one user exactly the rights of the user's roles - reading, stock, and administration data.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-api-authorization.ps1 --help   (or test-api-authorization.bat /?)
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
  test-api-authorization  (version 1.0.0, category 31-sso)

PURPOSE
  Test that the API gives one user exactly the rights of the user's roles -
  reading, stock, and administration data.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  runs a controlled experiment against the sign-on flows and reports whether
  the result matches what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-api-authorization.sh [OPTIONS]
  Windows       test-api-authorization.bat [OPTIONS]
  PowerShell    .\test-api-authorization.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --user VALUE          Demonstration user to sign in [default: user1]
  --expect-products VALUE
                        Expected status of GET /api/products [default: 200]
  --expect-inventory VALUE
                        Expected status of GET /api/inventory [default: 200]
  --expect-admin VALUE  Expected status of GET /api/admin/status [default:
                        403]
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
    ./test-api-authorization.sh --namespace demo
    ./test-api-authorization.sh --namespace demo --user viewer --expect-inventory 403
    ./test-api-authorization.sh --namespace demo --user admin --expect-admin 200
  Windows
    test-api-authorization.bat --namespace demo
    test-api-authorization.bat --namespace demo --user viewer --expect-inventory 403
    test-api-authorization.bat --namespace demo --user admin --expect-admin 200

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
  Requests are sent with curl from a test pod inside the cluster
  (deploy-curl-test-pod). With STRICT mutual TLS use a pod with a sidecar:
  deploy-mesh-test-pod and --from-pod tk-mesh-test.
  Passwords and client secrets are read from Kubernetes Secrets and sent on
  standard input; they never appear on a command line, in a log or in the
  output.
  Users are signed in with the Authorization Code flow with PKCE, exactly
  like a browser does. The password grant ('direct access grants') stays
  switched off.
  Only read requests are sent: the test changes no data.
  test-role-access runs this comparison for all four demonstration users at
  once.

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
  test-role-access, test-api-authentication, test-authorization-policy,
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
Initialize-Tk @{ Name = 'test-api-authorization'; Purpose = 'Test that the API gives one user exactly the rights of the user''s roles - reading, stock, and administration data.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'user' 'value' 'user1' 'name' 0 'Demonstration user to sign in'
Add-TkArg 'expect-products' 'value' '200' 'enum:200,403' 0 'Expected status of GET /api/products'
Add-TkArg 'expect-inventory' 'value' '200' 'enum:200,403' 0 'Expected status of GET /api/inventory'
Add-TkArg 'expect-admin' 'value' '403' 'enum:200,403' 0 'Expected status of GET /api/admin/status'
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
    Invoke-TkReport @('API authorization test')
    Invoke-TkField @('User', "$($Opt['user'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('The user signs in and receives an access token', 'ok', '', '10', 'The sign-in did not complete; the message above names the step.', 'test-oidc-login diagnose-sso', 'fn', 'tk_token_user_to', "$(Get-TkVal 'TMP')/authz.token", "$($Opt['realm'])", 'java-web-client', "$(Get-TkVal 'NS')", "$($Opt['user'])", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'access')
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/authz.token", 'iss'))) {
        Invoke-TkShow @('Roles in the token', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/authz.token", 'roles')
        Invoke-TkCheck @("GET /api/products answers $($Opt['expect-products']) (roles viewer, user, developer, admin may read)", 'eq', "$($Opt['expect-products'])", '15', 'Unexpected status. 401 = the token is not accepted at all.', 'decode-jwt get-keycloak-user', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/products", "$(Get-TkVal 'TMP')/authz.token", "$($Opt['max-time'])")
        Invoke-TkCheck @("GET /api/inventory answers $($Opt['expect-inventory']) (roles user, developer, admin)", 'eq', "$($Opt['expect-inventory'])", '15', 'Unexpected status.', 'decode-jwt get-keycloak-user', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/inventory", "$(Get-TkVal 'TMP')/authz.token", "$($Opt['max-time'])")
        Invoke-TkCheck @("GET /api/admin/status answers $($Opt['expect-admin']) (role admin only)", 'eq', "$($Opt['expect-admin'])", '15', 'Unexpected status.', 'decode-jwt get-keycloak-user', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/admin/status", "$(Get-TkVal 'TMP')/authz.token", "$($Opt['max-time'])")
    } else {
        Invoke-TkSkip @('API calls', 'the sign-in did not return a token')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
