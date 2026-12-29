# =============================================================================
# check-oidc-redirect.ps1 - Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\check-oidc-redirect.ps1 --help   (or check-oidc-redirect.bat /?)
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
  check-oidc-redirect  (version 1.0.0, category 31-sso)

PURPOSE
  Check that an application sends visitors to the right Keycloak address,
  with PKCE, and that its redirect address is the registered one.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  inspects the sign-on flows and tells you PASS or FAIL for each thing it
  looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-oidc-redirect.sh [OPTIONS]
  Windows       check-oidc-redirect.bat [OPTIONS]
  PowerShell    .\check-oidc-redirect.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --client VALUE        Sign-in client [default: java-web-client]
  --host VALUE          Public host name of the application (default:
                        APPLICATION_HOST, for java-admin ADMIN_HOST)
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
    ./check-oidc-redirect.sh --namespace demo
    ./check-oidc-redirect.sh --namespace demo --client java-admin
    ./check-oidc-redirect.sh --namespace demo --output json
  Windows
    check-oidc-redirect.bat --namespace demo
    check-oidc-redirect.bat --namespace demo --client java-admin
    check-oidc-redirect.bat --namespace demo --output json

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
  The application is asked directly (not through the gateway), so the
  redirect address it would send is built from the internal name. Through
  the gateway it is https://HOST/login/oauth2/code/keycloak; that needs the
  gateway on port 443.
  A redirect loop in the browser usually means a session cookie that is not
  accepted (http instead of https, or two replicas without sticky sessions).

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
  configure-oidc-client, configure-keycloak-redirect-uri, check-oidc-issuer,
  test-sso-login, diagnose-sso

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
Initialize-Tk @{ Name = 'check-oidc-redirect'; Purpose = 'Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'client' 'value' 'java-web-client' 'enum:java-web-client,java-admin' 0 'Sign-in client'
Add-TkArg 'host' 'value' '' 'host' 0 'Public host name of the application (default: APPLICATION_HOST, for java-admin ADMIN_HOST)'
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
    if (-not $Opt['host']) {
        if ("$($Opt['client'])" -ceq 'java-admin') {
            $Opt['host'] = "$(Get-TkVal 'CFG.ADMIN_HOST')"
        } else {
            $Opt['host'] = "$(Get-TkVal 'CFG.APPLICATION_HOST')"
        }
    }
    $Opt['kns'] = "$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')"
    $Opt['app'] = "http://$($Opt['client']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080"
    $Opt['auth'] = "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])/protocol/openid-connect/auth"
    Invoke-TkReport @("Redirect check for $($Opt['client'])")
    Invoke-TkField @('Application', "$($Opt['app'])")
    Invoke-TkField @('Registered', "https://$($Opt['host'])/login/oauth2/code/keycloak")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('Keycloak has the redirect address registered exactly', 'match', "(^|[^A-Za-z0-9*])https://$($Opt['host'])/login/oauth2/code/keycloak([^A-Za-z0-9/*]|`$)", '8', 'The client in Keycloak does not list this redirect address. Keycloak then shows ''Invalid parameter: redirect_uri'' instead of the login page.', 'configure-oidc-client configure-keycloak-redirect-uri describe-keycloak-client', 'fn', 'tk_kc', "$($Opt['kns'])", 'get', 'clients', '-r', "$($Opt['realm'])", '-q', "clientId=$($Opt['client'])", '--fields', 'redirectUris')
    Invoke-TkWcheck @('No wildcard redirect address is registered', 'nomatch', '[*]', '8', 'A wildcard redirect address lets an attacker receive sign-in codes. Register exact addresses only.', 'configure-keycloak-redirect-uri', 'fn', 'tk_kc', "$($Opt['kns'])", 'get', 'clients', '-r', "$($Opt['realm'])", '-q', "clientId=$($Opt['client'])", '--fields', 'redirectUris')
    Invoke-TkCheck @('The application sends visitors to its sign-in address', 'match', '^30[0-9] .*/oauth2/authorization/keycloak$', '15', 'A protected page did not answer with a redirect to /oauth2/authorization/keycloak. 000 = the application did not answer.', 'get-java-application-status get-java-application-logs', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['app'])/session", "$($Opt['max-time'])")
    Invoke-TkCheck @('From there the browser is sent to Keycloak''s PUBLIC address', 'match', "^30[0-9] $($Opt['auth'])[?]", '8', 'The application redirects to another address than the public Keycloak address. Check APP_OIDC_ISSUER_URI of the deployment.', 'check-oidc-issuer', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['app'])/oauth2/authorization/keycloak", "$($Opt['max-time'])")
    Invoke-TkCheck @('The sign-in request uses the Authorization Code flow', 'match', 'response_type=code', '8', 'The request does not ask for a code.', '', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['app'])/oauth2/authorization/keycloak", "$($Opt['max-time'])")
    Invoke-TkCheck @('The sign-in request uses PKCE with SHA-256', 'match', 'code_challenge_method=S256', '8', 'No PKCE challenge in the sign-in request.', '', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['app'])/oauth2/authorization/keycloak", "$($Opt['max-time'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
