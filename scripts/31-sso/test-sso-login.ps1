# =============================================================================
# test-sso-login.ps1 - Test the whole sign-in journey - public page, redirect to Keycloak, sign-in, and a call to the API with the user's token.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-sso-login.ps1 --help   (or test-sso-login.bat /?)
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
  test-sso-login  (version 1.0.0, category 31-sso)

PURPOSE
  Test the whole sign-in journey - public page, redirect to Keycloak,
  sign-in, and a call to the API with the user's token.

SIMPLE EXPLANATION
  A new student walks the whole way once: reads the notice board in the hall
  (public page), knocks at the classroom (protected page), is sent to the
  front office, signs in there, comes back with a hall pass, and uses the
  pass in the library next door (the API).

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-sso-login.sh [OPTIONS]
  Windows       test-sso-login.bat [OPTIONS]
  PowerShell    .\test-sso-login.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --user VALUE          Demonstration user to sign in [default: user1]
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
    ./test-sso-login.sh --namespace demo
    ./test-sso-login.sh --namespace demo --user admin
    ./test-sso-login.sh --namespace demo --from-pod tk-mesh-test --output json
  Windows
    test-sso-login.bat --namespace demo
    test-sso-login.bat --namespace demo --user admin
    test-sso-login.bat --namespace demo --from-pod tk-mesh-test --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl get deployment java-home -o name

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
  The numbers are the steps of the sign-in journey in
  docs/22-Single-Sign-On.md.
  Step 10 (Istio workload policies) is tested by test-authorization-policy
  and verify-mtls.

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
  test-oidc-login, test-sso-logout, test-role-access, test-public-home,
  test-protected-page, check-oidc-redirect, diagnose-sso,
  generate-sso-report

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
Initialize-Tk @{ Name = 'test-sso-login'; Purpose = 'Test the whole sign-in journey - public page, redirect to Keycloak, sign-in, and a call to the API with the user''s token.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'user' 'value' 'user1' 'name' 0 'Demonstration user to sign in'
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
    $Opt['web'] = "http://java-web-client.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080"
    $Opt['api'] = "http://java-api-server.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080"
    $Opt['auth'] = "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])/protocol/openid-connect/auth"
    Invoke-TkReport @('Single sign-on test')
    Invoke-TkField @('User', "$($Opt['user'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    if ((Test-TkOk @('kn', 'get', 'deployment', 'java-home', '-o', 'name'))) {
        Invoke-TkCheck @('1. The public home page needs no sign-in (200)', 'eq', '200', '15', 'The home page must be reachable for everybody.', 'test-public-home get-java-application-status', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "http://java-home.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080/", '', "$($Opt['max-time'])")
    } else {
        Invoke-TkSkip @('1. The public home page', 'java-home is not deployed')
    }
    Invoke-TkCheck @('2. A protected page of the web application redirects instead of showing content', 'match', '^30[0-9] .*/oauth2/authorization/keycloak$', '15', 'A protected page answered without a redirect to the sign-in address. 200 would mean it is not protected.', 'test-protected-page get-java-application-status', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['web'])/profile", "$($Opt['max-time'])")
    Invoke-TkCheck @('3. The browser is sent to Keycloak (public address, code flow, PKCE)', 'match', "^30[0-9] $($Opt['auth'])[?].*code_challenge_method=S256", '8', 'The redirect does not go to Keycloak''s public authorization address with a PKCE challenge.', 'check-oidc-redirect check-oidc-issuer', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['web'])/oauth2/authorization/keycloak", "$($Opt['max-time'])")
    Invoke-TkCheck @('4.-6. The user signs in at Keycloak and the code is swapped for tokens', 'ok', '', '10', 'The sign-in did not complete; the message above names the step.', 'test-oidc-login check-oidc-redirect diagnose-sso', 'fn', 'tk_token_user_to', "$(Get-TkVal 'TMP')/sso.token", "$($Opt['realm'])", 'java-web-client', "$(Get-TkVal 'NS')", "$($Opt['user'])", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'access')
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/sso.token", 'iss'))) {
        Invoke-TkCheck @('8.-9. The API accepts the user''s access token (GET /api/security/identity: 200)', 'eq', '200', '15', '401 = the API does not accept the token (issuer, audience, keys).', 'test-java-api check-oidc-audience check-jwks diagnose-401', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/security/identity", "$(Get-TkVal 'TMP')/sso.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('11. Business permissions hold: the token is refused for administration data unless the user is an administrator', 'match', '^(200|403)$', '15', 'Unexpected status for /api/admin/status.', 'test-role-access', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['api'])/api/admin/status", "$(Get-TkVal 'TMP')/sso.token", "$($Opt['max-time'])")
        Invoke-TkCheck @('12. The same user can sign in to the second application (java-admin) with the same Keycloak account', 'ok', '', '10', 'The sign-in through client java-admin did not complete.', 'test-oidc-login check-oidc-redirect', 'fn', 'tk_token_user_to', "$(Get-TkVal 'TMP')/sso2.token", "$($Opt['realm'])", 'java-admin', "$(Get-TkVal 'NS')", "$($Opt['user'])", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'id')
    } else {
        Invoke-TkSkip @('8.-12. Calls with the user''s token', 'the sign-in did not return a token')
    }
    Invoke-TkInfoline @('Not covered by this test (needs a real browser): step 7, the session cookie of the web application, and step 12 WITHOUT typing the password again (the browser reuses Keycloak''s session cookie). Do it by hand as described in docs/22-Single-Sign-On.md, or run the browser test in tests/e2e.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
