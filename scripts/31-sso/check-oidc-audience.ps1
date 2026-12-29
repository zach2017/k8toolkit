# =============================================================================
# check-oidc-audience.ps1 - Check that tokens for the API carry its name as audience, and that the API asks for it.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\check-oidc-audience.ps1 --help   (or check-oidc-audience.bat /?)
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
  check-oidc-audience  (version 1.0.0, category 31-sso)

PURPOSE
  Check that tokens for the API carry its name as audience, and that the API
  asks for it.

SIMPLE EXPLANATION
  A concert ticket says which hall it is for. A ticket for hall B does not
  get you into hall A, even though it is genuine. The audience is that line
  on the token: the API only accepts tokens made out to it.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-oidc-audience.sh [OPTIONS]
  Windows       check-oidc-audience.bat [OPTIONS]
  PowerShell    .\check-oidc-audience.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --client VALUE        Client to fetch a token with (client credentials)
                        [default: java-service-client]
  --audience VALUE      Audience the API requires [default: java-api-server]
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
    ./check-oidc-audience.sh --namespace demo
    ./check-oidc-audience.sh --namespace demo --client java-service-client --audience java-api-server --output json
  Windows
    check-oidc-audience.bat --namespace demo
    check-oidc-audience.bat --namespace demo --client java-service-client --audience java-api-server --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl get deployments -o go-template=<fields>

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
  Keycloak adds the audience with an 'audience' protocol mapper on the
  client (the realm of this toolkit does that for every client that calls
  the API).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod
  get, list deployments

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
  configure-keycloak-audience, check-oidc-issuer, decode-jwt,
  test-api-authentication, diagnose-401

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
Initialize-Tk @{ Name = 'check-oidc-audience'; Purpose = 'Check that tokens for the API carry its name as audience, and that the API asks for it.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'client' 'value' 'java-service-client' 'name' 0 'Client to fetch a token with (client credentials)'
Add-TkArg 'audience' 'value' 'java-api-server' 'name' 0 'Audience the API requires'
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
    Invoke-TkReport @('Audience check')
    Invoke-TkField @('Audience', "$($Opt['audience'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkEvidence @('Audience required by the applications (deployment: APP_OIDC_AUDIENCE)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "APP_OIDC_AUDIENCE"}}{{$n}}: {{.value}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'deployments')
    Invoke-TkCheck @("Keycloak issues a token to $($Opt['client'])", 'ok', '', '10', 'No token. Check the client secret and that the client may use client credentials.', 'test-client-credentials sync-keycloak-client-secret', 'fn', 'tk_token_client_to', "$(Get-TkVal 'TMP')/aud.token", "$($Opt['realm'])", "$($Opt['client'])", "$(Get-TkVal 'NS')", "$(Get-TkVal 'NS')", "$($Opt['from-pod'])")
    if ((Test-TkOk @('fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/aud.token", 'aud'))) {
        Invoke-TkShow @('Audience in the token (aud)', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/aud.token", 'aud')
        Invoke-TkCheck @("The token names $($Opt['audience']) as audience", 'match', "(^|[^A-Za-z0-9-])$($Opt['audience'])([^A-Za-z0-9-]|`$)", '8', "The API will refuse this token (401): its 'aud' claim does not contain $($Opt['audience']). Add an audience mapper to the client.", 'configure-keycloak-audience decode-jwt', 'fn', 'tk_jwt_claim', "$(Get-TkVal 'TMP')/aud.token", 'aud')
    } else {
        Invoke-TkSkip @('Audience in the token', 'no token was issued')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
