# =============================================================================
# test-public-home.ps1 - Test that the public home page and its assets need no sign-in, and that nothing else is served there.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\test-public-home.ps1 --help   (or test-public-home.bat /?)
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
  test-public-home  (version 1.0.0, category 31-sso)

PURPOSE
  Test that the public home page and its assets need no sign-in, and that
  nothing else is served there.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  runs a controlled experiment against the sign-on flows and reports whether
  the result matches what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-public-home.sh [OPTIONS]
  Windows       test-public-home.bat [OPTIONS]
  PowerShell    .\test-public-home.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --service VALUE       Service of the home page [default: java-home]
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
    ./test-public-home.sh --namespace demo
    ./test-public-home.sh --namespace demo --output json
  Windows
    test-public-home.bat --namespace demo
    test-public-home.bat --namespace demo --output json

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
  Through the gateway test the same page with test-gateway-route --host
  HOME_HOST.
  Public on purpose: the home page, its style sheet, script and icon. Health
  checks are on the management port and never pass the gateway.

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
  test-protected-page, test-sso-login, deploy-java-home, test-gateway-route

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
Initialize-Tk @{ Name = 'test-public-home'; Purpose = 'Test that the public home page and its assets need no sign-in, and that nothing else is served there.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' 'java-home' 'k8sname' 0 'Service of the home page'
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
    $Opt['base'] = "http://$($Opt['service']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080"
    Invoke-TkReport @('Public home page test')
    Invoke-TkField @('Address', "$($Opt['base'])")
    Invoke-TkCheck @('The test pod is Ready', 'eq', 'True', '6', 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).', 'deploy-curl-test-pod deploy-mesh-test-pod', 'tpl', '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}', 'pod', "$($Opt['from-pod'])")
    Invoke-TkCheck @('The home page is public (200)', 'eq', '200', '15', '000 = no answer; 403 = a mesh policy does not allow the caller (inside a mesh only the gateway may call the home page: test through the gateway with test-gateway-route).', 'get-java-application-status get-authorization-policies', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/", '', "$($Opt['max-time'])")
    Invoke-TkCheck @('The home page does not redirect to a login', 'nomatch', '^30[0-9]', '15', 'The public page must not ask for a sign-in.', 'get-authorization-policies', 'fn', 'tk_pod_location', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "$($Opt['base'])/", "$($Opt['max-time'])")
    Invoke-TkCheck @('Its style sheet is public (200)', 'eq', '200', '15', 'A public page needs its assets to be public too.', '', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/css/toolkit.css", '', "$($Opt['max-time'])")
    Invoke-TkCheck @('Its script is public (200)', 'eq', '200', '15', 'A public page needs its assets to be public too.', '', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/js/toolkit.js", '', "$($Opt['max-time'])")
    Invoke-TkCheck @('Anything else is refused (403)', 'eq', '403', '15', 'Only the page and its assets should exist.', '', 'fn', 'tk_pod_http', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", 'GET', "$($Opt['base'])/internal/settings", '', "$($Opt['max-time'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
