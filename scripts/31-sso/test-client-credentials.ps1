# =============================================================================
# test-client-credentials.ps1 - Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-client-credentials.ps1 --help   (or test-client-credentials.bat /?)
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
  test-client-credentials  (version 1.0.0, category 31-sso)

PURPOSE
  Test the sign-in of a program (OAuth 2.0 Client Credentials) from token
  request to a successful API call.

SIMPLE EXPLANATION
  The delivery truck shows its own delivery card at the office, gets a day
  ticket and drives through the goods entrance. This test follows the truck:
  is the card accepted, is the ticket made out correctly, and does the gate
  open?

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-client-credentials.sh [OPTIONS]
  Windows       test-client-credentials.bat [OPTIONS]
  PowerShell    .\test-client-credentials.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --client VALUE        Client that signs in for itself [default:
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
    ./test-client-credentials.sh --namespace demo
    ./test-client-credentials.sh --namespace demo --from-pod tk-mesh-test
    ./test-client-credentials.sh --namespace demo --output json
  Windows
    test-client-credentials.bat --namespace demo
    test-client-credentials.bat --namespace demo --from-pod tk-mesh-test
    test-client-credentials.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl get secret <client>-oidc -o name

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
  Tokens are short-lived (a few minutes by default). They are kept in
  private temporary files and deleted when the script ends.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod
  get, list secret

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
  test-service-account-access, get-access-token,
  sync-keycloak-client-secret, deploy-java-service-client, diagnose-oidc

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
Initialize-Tk @{ Name = 'test-client-credentials'; Purpose = 'Test the sign-in of a program (OAuth 2.0 Client Credentials) from token request to a successful API call.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'client' 'value' 'java-service-client' 'name' 0 'Client that signs in for itself'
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
    Invoke-TkReport @('Client credentials test')
    Invoke-TkField @('Client', "$($Opt['client'])")
    Invoke-TkField @('API', "$($Opt['base'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @("The client secret exists in Kubernetes (Secret $($Opt['client'])-oidc)", 'ok', '', '6', "The Secret is missing in namespace $(Get-TkVal 'NS').", 'create-keycloak-client-secret configure-sso', 'kn', 'get', 'secret', "$($Opt['client'])-oidc", '-o', 'name')
    if ((Test-TkOk @('kn', 'get', 'secret', "$($Opt['client'])-oidc", '-o', 'name'))) {
        Invoke-TkCheck @('Keycloak issues an access token for the client', 'ok', '', '10', 'unauthorized_client or invalid_client: the secret in Kubernetes differs from the one in Keycloak, or the client may not use client credentials (service accounts).', 'sync-keycloak-client-secret describe-keycloak-client', 'fn', 'tk_token_client_to', "$(Get-TkVal 'TMP')/cc.token", "$($Opt['realm'])", "$($Opt['client'])", "$(Get-TkVal 'NS')", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])")
    }
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/cc.token", 'iss'))) {
        Invoke-TkCheck @('The token comes from the expected issuer', 'eq', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])", '8', 'Another issuer than the applications expect.', 'check-oidc-issuer', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/cc.token", 'iss')
        Invoke-TkCheck @('The token was issued to this client (azp)', 'eq', "$($Opt['client'])", '8', 'Unexpected client in the token.', 'decode-jwt', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/cc.token", 'azp')
        Invoke-TkCheck @('The token is meant for the API (aud)', 'match', "(^|[^A-Za-z0-9-])$($Opt['api'])([^A-Za-z0-9-]|`$)", '8', "The API will refuse the token: its audience does not contain $($Opt['api']).", 'configure-keycloak-audience check-oidc-audience', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/cc.token", 'aud')
        Invoke-TkCheck @('The API accepts the token (GET /api/products: 200)', 'eq', '200', '15', '401 = the API does not accept the token (issuer, audience, keys). 403 = the service account lacks the role service-reader. 000 = the API did not answer.', 'test-java-api decode-jwt diagnose-401 diagnose-403', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/api/products", "$(Get-TkVal 'TMP')/cc.token", "$($Opt['max-time'])")
    } else {
        Invoke-TkSkip @('Token checks and API call', 'no token was issued')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
