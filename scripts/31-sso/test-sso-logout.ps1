# =============================================================================
# test-sso-logout.ps1 - Test that a logout really ends the Keycloak session - afterwards the refresh token is refused.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-sso-logout.ps1 --help   (or test-sso-logout.bat /?)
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
  test-sso-logout  (version 1.0.0, category 31-sso)

PURPOSE
  Test that a logout really ends the Keycloak session - afterwards the
  refresh token is refused.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  runs a controlled experiment against the sign-on flows and reports whether
  the result matches what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-sso-logout.sh [OPTIONS]
  Windows       test-sso-logout.bat [OPTIONS]
  PowerShell    .\test-sso-logout.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --user VALUE          Demonstration user to sign in and out [default:
                        user1]
  --client VALUE        Sign-in client [default: java-web-client]
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --from-pod VALUE      Test pod that sends the requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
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
    ./test-sso-logout.sh --namespace demo
    ./test-sso-logout.sh --namespace demo --user admin --client java-admin --output json
  Windows
    test-sso-logout.bat --namespace demo
    test-sso-logout.bat --namespace demo --user admin --client java-admin --output json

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
  The test uses Keycloak's logout endpoint with the refresh token, as an
  application's back channel would. The browser part (cookies, redirect back
  to the application) needs a browser: see docs/22-Single-Sign-On.md and
  tests/e2e.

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
  test-sso-login, test-session-expiration, get-keycloak-sessions,
  logout-keycloak-user, check-oidc-discovery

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
Initialize-Tk @{ Name = 'test-sso-logout'; Purpose = 'Test that a logout really ends the Keycloak session - afterwards the refresh token is refused.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'user' 'value' 'user1' 'name' 0 'Demonstration user to sign in and out'
Add-TkArg 'client' 'value' 'java-web-client' 'enum:java-web-client,java-admin' 0 'Sign-in client'
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['kns'] = "$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')"
    Invoke-TkReport @('Single logout test')
    Invoke-TkField @('User', "$($Opt['user'])")
    Invoke-TkField @('Client', "$($Opt['client'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('Keycloak publishes a logout address (end_session_endpoint)', 'nonempty', '', '8', 'Without it applications cannot end the Keycloak session.', 'check-oidc-discovery', 'fn', 'tk_kc', "$($Opt['kns'])", 'oidc', "$($Opt['realm'])", 'end_session_endpoint')
    Invoke-TkCheck @('The applications are allowed to send the browser back after logout (post-logout address registered)', 'nonempty', '', '8', 'No post-logout redirect address is registered for the client: Keycloak shows its own page after logout instead of returning to the application.', 'describe-keycloak-client upgrade-keycloak-realm', 'fn', 'tk_kc', "$($Opt['kns'])", 'get', 'clients', '-r', "$($Opt['realm'])", '-q', "clientId=$($Opt['client'])", '--fields', 'attributes')
    Invoke-TkCheck @('Sign in, log out at Keycloak, try the refresh token again: it is refused', 'ok', '', '8', 'After the logout the session was still usable, or the sign-in or logout request failed (see the message above).', 'get-keycloak-sessions logout-keycloak-user diagnose-sso', 'fn', 'tk_sso_logout_check', "$($Opt['realm'])", "$($Opt['client'])", "$(Get-TkVal 'NS')", "$($Opt['user'])", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])")
    Invoke-TkInfoline @('What logout ends: (1) the session in the application (its cookie), (2) the single sign-on session in Keycloak. java-web-client and java-admin end both: POST /logout, then a redirect to Keycloak''s logout address. An access token that was already issued stays valid until it expires (a few minutes) - keep token lifetimes short.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
