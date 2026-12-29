# =============================================================================
# get-access-token.ps1 - Fetch a token from Keycloak into a private file - for a program (client credentials) or for a demonstration user (browser-style sign-in).
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\get-access-token.ps1 --help   (or get-access-token.bat /?)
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
  get-access-token  (version 1.0.0, category 31-sso)

PURPOSE
  Fetch a token from Keycloak into a private file - for a program (client
  credentials) or for a demonstration user (browser-style sign-in).

SIMPLE EXPLANATION
  This script goes to the front office for you and brings back a hall pass
  in a sealed envelope. It never reads the pass aloud. A program gets its
  pass by showing its own delivery card; a person gets one by signing in.

WHEN TO USE
  - You want to see the current sign-on flows.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-access-token.sh --token-file VALUE [OPTIONS]
  Windows       get-access-token.bat --token-file VALUE [OPTIONS]
  PowerShell    .\get-access-token.ps1 --token-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --token-file VALUE    File to write the token to (created with private
                        permissions)

OPTIONAL ARGUMENTS
  --client VALUE        Client (default: java-service-client; with --user:
                        java-web-client)
  --user VALUE          Demonstration user to sign in (admin, developer,
                        user1, viewer). Without it the client signs in for
                        itself
  --token VALUE         Which token to save (id and refresh only with
                        --user) [default: access]
  --force               Overwrite the file if it exists
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --from-pod VALUE      Test pod that sends the requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./get-access-token.sh --namespace demo --token-file ./output/service.token
    ./get-access-token.sh --namespace demo --user user1 --token-file ./output/user1.token
    ./get-access-token.sh --namespace demo --user admin --client java-admin --token-file ./output/admin.token --force
  Windows
    get-access-token.bat --namespace demo --token-file .\output/service.token
    get-access-token.bat --namespace demo --user user1 --token-file .\output/user1.token
    get-access-token.bat --namespace demo --user admin --client java-admin --token-file .\output/admin.token --force

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get pod <from-pod> -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Passwords and client secrets are read from Kubernetes Secrets and sent on
  standard input; they never appear on a command line, in a log or in the
  output.
  Users are signed in with the Authorization Code flow with PKCE, exactly
  like a browser does. The password grant ('direct access grants') stays
  switched off.
  The token is never printed. Treat the file like a password: whoever has it
  can call the API until it expires (a few minutes).
  The client secret comes from the Secret CLIENT-oidc in the namespace, the
  user password from keycloak-demo-users in Keycloak's namespace.
  The request runs in the test pod (deploy-curl-test-pod); jq (and for
  --user openssl) is needed on this computer for the Bash version.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  decode-jwt, test-java-api, test-client-credentials, test-oidc-login,
  deploy-curl-test-pod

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
Initialize-Tk @{ Name = 'get-access-token'; Purpose = 'Fetch a token from Keycloak into a private file - for a program (client credentials) or for a demonstration user (browser-style sign-in).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'client' 'value' '' 'name' 0 'Client (default: java-service-client; with --user: java-web-client)'
Add-TkArg 'user' 'value' '' 'name' 0 'Demonstration user to sign in (admin, developer, user1, viewer). Without it the client signs in for itself'
Add-TkArg 'token' 'value' 'access' 'enum:access,id,refresh' 0 'Which token to save (id and refresh only with --user)'
Add-TkArg 'token-file' 'value' '' 'path' 1 'File to write the token to (created with private permissions)'
Add-TkArg 'force' 'flag' '' '' 0 'Overwrite the file if it exists'
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('kn', 'get', 'pod', "$($Opt['from-pod'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Test pod $($Opt['from-pod']) was not found in namespace $(Get-TkVal 'NS'). Create it with deploy-curl-test-pod.")
    }
    if ($Opt['user']) {
        if (-not $Opt['client']) { $Opt['client'] = 'java-web-client' }
        Invoke-TkSaveTo @("$($Opt['token-file'])", 'fn', 'tk_token_user', "$($Opt['realm'])", "$($Opt['client'])", "$(Get-TkVal 'NS')", "$($Opt['user'])", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['token'])")
    } else {
        if ("$($Opt['token'])" -cne 'access') {
            Invoke-TkFail @('2', 'A client that signs in for itself only receives an access token. Use --user for an id or refresh token.')
        }
        if (-not $Opt['client']) { $Opt['client'] = 'java-service-client' }
        Invoke-TkSaveTo @("$($Opt['token-file'])", 'fn', 'tk_token_client', "$($Opt['realm'])", "$($Opt['client'])", "$(Get-TkVal 'NS')", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])")
    }
    if ("$($Opt['token'])" -cne 'refresh') {
        Invoke-TkShow @('Seconds until the token expires', 'fn', 'tk_jwt_seconds_left', "$($Opt['token-file'])")
    }
    Invoke-TkNote @("The token is in $($Opt['token-file']) (readable only by you). Look inside with decode-jwt --token-file $($Opt['token-file']); use it with test-java-api --token-file $($Opt['token-file']). Delete the file when you are done.")
}

Start-Tk { Invoke-Main }
