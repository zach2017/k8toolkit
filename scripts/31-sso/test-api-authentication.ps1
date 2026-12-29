# =============================================================================
# test-api-authentication.ps1 - Test that the API tells callers apart - no token, a forged token, an outdated token and a real token.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-api-authentication.ps1 --help   (or test-api-authentication.bat /?)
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
  test-api-authentication  (version 1.0.0, category 31-sso)

PURPOSE
  Test that the API tells callers apart - no token, a forged token, an
  outdated token and a real token.

SIMPLE EXPLANATION
  Authentication answers one question: who are you? The guard is tested with
  four visitors: one with no badge, one with a badge drawn by hand, one with
  last year's badge, and one with a real badge. Only the last may be let in
  - what he may do inside is the next question (authorization).

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-api-authentication.sh [OPTIONS]
  Windows       test-api-authentication.bat [OPTIONS]
  PowerShell    .\test-api-authentication.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --api VALUE           Service of the API [default: java-api-server]
  --path VALUE          Protected path to call [default: /api/products]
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
    ./test-api-authentication.sh --namespace demo
    ./test-api-authentication.sh --namespace demo --path /api/inventory
    ./test-api-authentication.sh --namespace demo --from-pod tk-mesh-test --output json
  Windows
    test-api-authentication.bat --namespace demo
    test-api-authentication.bat --namespace demo --path /api/inventory
    test-api-authentication.bat --namespace demo --from-pod tk-mesh-test --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl get secret java-service-client-oidc -o name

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
  401 = 'I do not know who you are' (no or invalid token). 403 = 'I know
  you, but you may not do this'.
  The forged and the outdated token are fixed texts, not secrets.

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
  test-api-authorization, test-java-api, test-jwt-authentication,
  check-jwks, diagnose-401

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
Initialize-Tk @{ Name = 'test-api-authentication'; Purpose = 'Test that the API tells callers apart - no token, a forged token, an outdated token and a real token.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'api' 'value' 'java-api-server' 'k8sname' 0 'Service of the API'
Add-TkArg 'path' 'value' '/api/products' 'path-abs' 0 'Protected path to call'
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

$Tpl_forged_token = (@'
this.is-not.a-valid-token
'@) -replace "`r", ''

$Tpl_expired_token = (@'
eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL2tleWNsb2FrLmRlbW8ubG9jYWwvcmVhbG1zL2RlbW9yZWFsbSIsInN1YiI6ImV4cGlyZWQtZGVtby10b2tlbiIsImF1ZCI6ImphdmEtYXBpLXNlcnZlciIsImV4cCI6MTYwMDAwMDAwMCwiaWF0IjoxNTk5OTk5NzAwfQ.
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['url'] = "http://$($Opt['api']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080$($Opt['path'])"
    Invoke-TkReport @('API authentication test')
    Invoke-TkField @('Request', "GET $($Opt['url'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/forged.token", $Tpl_forged_token)
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/expired.token", $Tpl_expired_token)
    Invoke-TkCheck @('Without a token: refused (401, or 403 from a mesh policy)', 'match', '^(401|403)$', '15', 'The API answered without a token. 000 = no answer at all.', 'get-java-application-status get-authorization-policies', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['url'])", '', "$($Opt['max-time'])")
    Invoke-TkCheck @('The answer without a token is not a redirect to a login page', 'nomatch', '^30[0-9]', '15', 'An API must answer 401 or 403. A redirect to an HTML login page breaks API clients; the API is probably behind a browser sign-in (Option B) by mistake.', 'get-authorization-policies get-virtual-services', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['url'])", "$($Opt['max-time'])")
    Invoke-TkCheck @('With a forged token: refused (401)', 'eq', '401', '15', 'A made-up token was not refused with 401.', 'check-jwks diagnose-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['url'])", "$(Get-TkVal 'TMP')/forged.token", "$($Opt['max-time'])")
    Invoke-TkCheck @('With an outdated, unsigned token: refused (401)', 'eq', '401', '15', 'An invalid token was not refused with 401.', 'diagnose-jwt', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['url'])", "$(Get-TkVal 'TMP')/expired.token", "$($Opt['max-time'])")
    if ((Test-TkOk @('kn', 'get', 'secret', 'java-service-client-oidc', '-o', 'name'))) {
        Invoke-TkCheck @('Keycloak issues a real token (client java-service-client)', 'ok', '', '10', 'No token. Run test-client-credentials for the details.', 'test-client-credentials', 'fn', 'tk_token_client_to', "$(Get-TkVal 'TMP')/real.token", "$($Opt['realm'])", 'java-service-client', "$(Get-TkVal 'NS')", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])")
        if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/real.token", 'iss'))) {
            Invoke-TkCheck @('With the real token: accepted (not 401)', 'nomatch', '^(401|000)$', '15', 'The API refused a genuine token: issuer, audience or keys do not match.', 'check-oidc-issuer check-oidc-audience check-jwks diagnose-401', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['url'])", "$(Get-TkVal 'TMP')/real.token", "$($Opt['max-time'])")
        }
    } else {
        Invoke-TkSkip @('With a real token', 'Secret java-service-client-oidc is missing (configure-sso)')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
