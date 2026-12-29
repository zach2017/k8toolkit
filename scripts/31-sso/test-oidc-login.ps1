# =============================================================================
# test-oidc-login.ps1 - Sign one demonstration user in like a browser does and check the tokens Keycloak returns.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-oidc-login.ps1 --help   (or test-oidc-login.bat /?)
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
  test-oidc-login  (version 1.0.0, category 31-sso)

PURPOSE
  Sign one demonstration user in like a browser does and check the tokens
  Keycloak returns.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  runs a controlled experiment against the sign-on flows and reports whether
  the result matches what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-oidc-login.sh [OPTIONS]
  Windows       test-oidc-login.bat [OPTIONS]
  PowerShell    .\test-oidc-login.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --user VALUE          Demonstration user (admin, developer, user1, viewer)
                        [default: user1]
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
    ./test-oidc-login.sh --namespace demo
    ./test-oidc-login.sh --namespace demo --user admin --client java-admin
    ./test-oidc-login.sh --namespace demo --user viewer --output json
  Windows
    test-oidc-login.bat --namespace demo
    test-oidc-login.bat --namespace demo --user admin --client java-admin
    test-oidc-login.bat --namespace demo --user viewer --output json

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
  Tokens are short-lived (a few minutes by default). They are kept in
  private temporary files and deleted when the script ends.
  The redirect address is never opened: the test only reads the one-time
  code Keycloak attaches to it and swaps it for tokens.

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
  test-sso-login, get-access-token, check-oidc-redirect,
  export-demo-user-credentials, diagnose-sso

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
Initialize-Tk @{ Name = 'test-oidc-login'; Purpose = 'Sign one demonstration user in like a browser does and check the tokens Keycloak returns.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'user' 'value' 'user1' 'name' 0 'Demonstration user (admin, developer, user1, viewer)'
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
    Invoke-TkReport @('OpenID Connect sign-in test')
    Invoke-TkField @('User', "$($Opt['user'])")
    Invoke-TkField @('Client', "$($Opt['client'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('The sign-in works (Authorization Code flow with PKCE) and returns an ID token', 'ok', '', '10', 'The sign-in did not complete. The message above says at which step: no login form (client or redirect address), refused (password, disabled user), or no answer (Keycloak not reachable).', 'check-oidc-redirect get-keycloak-user diagnose-sso', 'fn', 'tk_token_user_to', "$(Get-TkVal 'TMP')/login.id", "$($Opt['realm'])", "$($Opt['client'])", "$(Get-TkVal 'NS')", "$($Opt['user'])", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'id')
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/login.id", 'iss'))) {
        Invoke-TkCheck @('The ID token comes from the expected issuer', 'eq', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])", '8', 'Another issuer than the applications expect: they would refuse the sign-in.', 'check-oidc-issuer', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/login.id", 'iss')
        Invoke-TkCheck @('The ID token is made out to the client (aud)', 'match', "(^|[^A-Za-z0-9-])$($Opt['client'])([^A-Za-z0-9-]|`$)", '8', 'The audience of an ID token must be the client that asked.', 'decode-jwt', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/login.id", 'aud')
        Invoke-TkCheck @('It names the user (preferred_username)', 'eq', "$($Opt['user'])", '8', 'Unexpected user name in the token.', 'decode-jwt', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/login.id", 'preferred_username')
        Invoke-TkCheck @('It carries the user''s roles (claim roles)', 'nonempty', '', '8', 'No roles claim: the applications cannot tell what the user may do. The realm needs the ''roles'' mapper for this client.', 'create-keycloak-protocol-mapper upgrade-keycloak-realm', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/login.id", 'roles')
        Invoke-TkShow @('Roles', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/login.id", 'roles')
        Invoke-TkShow @('Groups', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/login.id", 'groups')
    } else {
        Invoke-TkSkip @('Token checks', 'the sign-in did not return a token')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
