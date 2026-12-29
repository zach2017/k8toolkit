# =============================================================================
# test-protected-page.ps1 - Test that a protected page is not shown without sign-in - the visitor is redirected to the sign-in instead.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-protected-page.ps1 --help   (or test-protected-page.bat /?)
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
  test-protected-page  (version 1.0.0, category 31-sso)

PURPOSE
  Test that a protected page is not shown without sign-in - the visitor is
  redirected to the sign-in instead.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  runs a controlled experiment against the sign-on flows and reports whether
  the result matches what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-protected-page.sh [OPTIONS]
  Windows       test-protected-page.bat [OPTIONS]
  PowerShell    .\test-protected-page.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --service VALUE       Service of the application (direct test inside the
                        cluster) [default: java-web-client]
  --path VALUE          Protected path [default: /profile]
  --host VALUE          Test through the gateway instead: public host name
                        (needs --address and usually --cacert on a test
                        cluster)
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
    ./test-protected-page.sh --namespace demo
    ./test-protected-page.sh --namespace demo --service java-admin --path /dashboard
    ./test-protected-page.sh --namespace demo --output json
  Windows
    test-protected-page.bat --namespace demo
    test-protected-page.bat --namespace demo --service java-admin --path /dashboard
    test-protected-page.bat --namespace demo --output json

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
  Option A (the application signs users in): the redirect goes to
  /oauth2/authorization/keycloak of the application. Option B (sign-in at
  the gateway): the redirect goes to /oauth2/start of OAuth2 Proxy.
  A web PAGE redirects to the sign-in; an API answers 401 or 403. Mixing the
  two up is the most common SSO mistake.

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
  test-public-home, test-sso-login, check-oidc-redirect,
  configure-gateway-authentication, test-gateway-route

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
Initialize-Tk @{ Name = 'test-protected-page'; Purpose = 'Test that a protected page is not shown without sign-in - the visitor is redirected to the sign-in instead.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' 'java-web-client' 'k8sname' 0 'Service of the application (direct test inside the cluster)'
Add-TkArg 'path' 'value' '/profile' 'path-abs' 0 'Protected path'
Add-TkArg 'host' 'value' '' 'host' 0 'Test through the gateway instead: public host name (needs --address and usually --cacert on a test cluster)'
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
    $Opt['url'] = "http://$($Opt['service']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080$($Opt['path'])"
    if ($Opt['host']) {
        $Opt['url'] = "http://$(Get-TkVal 'CFG.ISTIO_GATEWAY_SERVICE').$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE').svc.$(Get-TkVal 'DOMAIN')$($Opt['path'])"
    }
    Invoke-TkReport @('Protected page test')
    Invoke-TkField @('Request', "GET $($Opt['url'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    if ($Opt['host']) {
        Invoke-TkInfoline @("Through the gateway Service with the host name $($Opt['host']) is tested by test-gateway-route --host $($Opt['host']) --path $($Opt['path']) --expect-status 302. This check asks the gateway Service directly and can only see whether it answers.")
    }
    Invoke-TkCheck @('Without a session the page is NOT shown (no 200)', 'nomatch', '^200 ', '15', 'The page answered with content although nobody is signed in: it is not protected.', 'get-java-application-status get-authorization-policies', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['url'])", "$($Opt['max-time'])")
    Invoke-TkCheck @('The visitor is redirected to a sign-in (30x)', 'match', '^30[0-9] ', '15', 'No redirect. 000 = no answer, 401 or 403 = refused without offering a sign-in (right for an API, wrong for a web page).', 'check-oidc-redirect diagnose-sso', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['url'])", "$($Opt['max-time'])")
    Invoke-TkShow @('Status and redirect target', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['url'])", "$($Opt['max-time'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
