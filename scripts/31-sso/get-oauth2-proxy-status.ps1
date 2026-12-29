# =============================================================================
# get-oauth2-proxy-status.ps1 - Show whether OAuth2 Proxy is installed and ready, and whether the mesh knows it as an external authorizer.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\get-oauth2-proxy-status.ps1 --help   (or get-oauth2-proxy-status.bat /?)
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
  get-oauth2-proxy-status  (version 1.0.0, category 31-sso)

PURPOSE
  Show whether OAuth2 Proxy is installed and ready, and whether the mesh
  knows it as an external authorizer.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  reads the current sign-on flows and shows them, so you can see what exists
  and how it is doing.

WHEN TO USE
  - You want to see the current sign-on flows.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-oauth2-proxy-status.sh [OPTIONS]
  Windows       get-oauth2-proxy-status.bat [OPTIONS]
  PowerShell    .\get-oauth2-proxy-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./get-oauth2-proxy-status.sh
    ./get-oauth2-proxy-status.sh --output json
  Windows
    get-oauth2-proxy-status.bat
    get-oauth2-proxy-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment oauth2-proxy -o name
  kubectl get deployment oauth2-proxy -o go-template=<fields>
  kubectl get secret oauth2-proxy-oidc -o go-template=<fields>
  kubectl get configmap istio --namespace=<istio_namespace> -o name
  kubectl get configmap istio --namespace=<istio_namespace> -o go-template=<fields>
  kubectl get authorizationpolicies.security.istio.io --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Secret values are never read; only the names of the keys.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployment
  get, list secret
  get, list configmap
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
  install-oauth2-proxy, configure-external-authorization,
  configure-gateway-authentication, diagnose-sso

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
Initialize-Tk @{ Name = 'get-oauth2-proxy-status'; Purpose = 'Show whether OAuth2 Proxy is installed and ready, and whether the mesh knows it as an external authorizer.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_images_of = (@'
{{range .spec.template.spec.containers}}{{.name}}={{.image}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_ready_of = (@'
{{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('OAuth2 Proxy status')
    if ((Test-TkOk @('kn', 'get', 'deployment', 'oauth2-proxy', '-o', 'name'))) {
        Invoke-TkShow @('Image', 'tpl', $Tpl_images_of, 'deployment', 'oauth2-proxy')
        Invoke-TkCheck @('All pods are Ready', 'match', '^([1-9][0-9]*)/\1$', '15', 'The proxy is not ready. Typical reasons: the Secret oauth2-proxy-oidc lacks a key, or the cookie secret has the wrong length.', 'get-deployment-logs get-secret-keys', 'tpl', $Tpl_ready_of, 'deployment', 'oauth2-proxy')
        Invoke-TkCheck @('The Secret has client-id, client-secret and cookie-secret', 'match', 'client-id.*client-secret.*cookie-secret', '14', 'A key is missing in Secret oauth2-proxy-oidc.', 'create-oauth2-proxy-secret get-secret-keys', 'tpl', '{{range $k, $v := .data}}{{$k}} {{end}}', 'secret', 'oauth2-proxy-oidc')
    } else {
        Invoke-TkSkip @('OAuth2 Proxy', 'not installed in this namespace (install-oauth2-proxy); only needed for sign-in at the gateway (Option B)')
    }
    if ((Test-TkOk @('k', 'get', 'configmap', 'istio', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '-o', 'name'))) {
        Invoke-TkWcheck @('The mesh knows the external authorizer ''oauth2-proxy''', 'nonempty', '', '14', 'The mesh configuration has no extension provider named oauth2-proxy.', 'configure-external-authorization', 'grep', 'name: *oauth2-proxy( |$)', 'ctpl', '{{.data.mesh}}', 'configmap', 'istio', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
        Invoke-TkEvidence @('Policies that send requests to an external authorizer (namespace/name: provider)', 'ctpl', '{{range .items}}{{if eq (or .spec.action "ALLOW") "CUSTOM"}}{{.metadata.namespace}}/{{.metadata.name}}: {{.spec.provider.name}}{{"\n"}}{{end}}{{end}}', 'authorizationpolicies.security.istio.io', '--all-namespaces')
    } else {
        Invoke-TkSkip @('Mesh configuration', 'Istio''s ConfigMap was not found (no self-managed Istio)')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
