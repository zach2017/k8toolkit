# =============================================================================
# diagnose-401.ps1 - Diagnose an HTTP 401 (Unauthorized) answer - the caller did not prove who it is.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-401.ps1 --help   (or diagnose-401.bat /?)
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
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
  diagnose-401  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose an HTTP 401 (Unauthorized) answer - the caller did not prove who
  it is.

SIMPLE EXPLANATION
  An HTTP status code is the short note a receptionist hands back. This
  script reads the building's rules to find out who wrote the note and why.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-401.sh [OPTIONS]
  Windows       diagnose-401.bat [OPTIONS]
  PowerShell    .\diagnose-401.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./diagnose-401.sh --namespace demo
    ./diagnose-401.sh --namespace demo --output markdown
  Windows
    diagnose-401.bat --namespace demo
    diagnose-401.bat --namespace demo --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get requestauthentications.security.istio.io --all-namespaces -o go-template=<fields>
  kubectl get statefulsets --namespace=<keycloak_namespace>
  --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get peerauthentications.security.istio.io --namespace=<keycloak_namespace> -o
  go-template=<fields>
  kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A 401 from the mesh means: a token was required and was missing, expired,
  malformed, from another issuer, for another audience, or could not be
  verified.
  Decide who answered: a 401 with the header 'www-authenticate: Bearer' and
  a short text body such as 'Jwt is expired' comes from the sidecar; a JSON
  error body comes from the Spring application. Then check the token itself
  with diagnose-jwt.
  The script reads configuration and state; it sends no request. To
  reproduce the answer use test-gateway-route or check-http-endpoint.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list requestauthentications
  get, list statefulsets
  get, list peerauthentications
  get, list authorizationpolicies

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
  diagnose-jwt, get-access-token, test-jwt-authentication, diagnose-network,
  diagnose-service, diagnose-istio-gateway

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'diagnose-401'; Purpose = 'Diagnose an HTTP 401 (Unauthorized) answer - the caller did not prove who it is.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_sts_not_ready = (@'
{{if not .items}}none found{{"\n"}}{{end}}{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('HTTP 401 diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkInfoline @('A 401 from the mesh means: a token was required and was missing, expired, malformed, from another issuer, for another audience, or could not be verified.')
    Invoke-TkEvidence @('Token rules that apply (RequestAuthentication: issuer, audiences)', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .spec.jwtRules}}{{$n}}: {{.issuer}}{{with .audiences}}, audiences {{range .}}{{.}} {{end}}{{end}}{{"\n"}}{{end}}{{end}}', 'requestauthentications.security.istio.io', '--all-namespaces')
    Invoke-TkCheck @('Keycloak is ready (it issues the tokens and publishes the keys)', 'empty', '', '15', 'Keycloak is not ready: no new tokens, and the mesh cannot refresh the keys.', 'diagnose-keycloak', 'ctpl', $Tpl_sts_not_ready, 'statefulsets', "--namespace=$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')", '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkWcheck @('istiod may fetch the keys from Keycloak', 'nonempty', '', '20', 'No port-level mutual TLS exception in Keycloak''s namespace: under STRICT, istiod cannot download the keys and refuses every token (''Jwks doesn''t have key to match kid'').', 'allow-keycloak-jwks check-keycloak-jwks', 'ctpl', '{{range .items}}{{if .spec.portLevelMtls}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}', 'peerauthentications.security.istio.io', "--namespace=$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')")
    Invoke-TkEvidence @('Policies that demand a token (AuthorizationPolicy with requestPrincipals)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.rules}}{{range .from}}{{with .source.requestPrincipals}}{{$n}}: {{range .}}{{.}} {{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'authorizationpolicies.security.istio.io')
    Invoke-TkInfoline @('Next: Decide who answered: a 401 with the header ''www-authenticate: Bearer'' and a short text body such as ''Jwt is expired'' comes from the sidecar; a JSON error body comes from the Spring application. Then check the token itself with diagnose-jwt.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
