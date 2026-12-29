# =============================================================================
# check-keycloak-hostname.ps1 - Check that Keycloak's configured hostname matches the profile and that it is an https address.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : .\check-keycloak-hostname.ps1 --help   (or check-keycloak-hostname.bat /?)
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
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
  check-keycloak-hostname  (version 1.0.0, category 24-keycloak)

PURPOSE
  Check that Keycloak's configured hostname matches the profile and that it
  is an https address.

SIMPLE EXPLANATION
  The hostname is the address printed on every ID card the office issues. If
  the office prints 'Main Street 1' while everyone visits it at 'Station
  Road 5', the cards look forged.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keycloak-hostname.sh [OPTIONS]
  Windows       check-keycloak-hostname.bat [OPTIONS]
  PowerShell    .\check-keycloak-hostname.ps1 [OPTIONS]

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
    ./check-keycloak-hostname.sh --namespace demo
    ./check-keycloak-hostname.sh --namespace demo --output json
  Windows
    check-keycloak-hostname.bat --namespace demo
    check-keycloak-hostname.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The issuer in tokens is PUBLIC-ADDRESS/realms/REALM. Applications compare
  it character for character.
  With backchannelDynamic, the token and key addresses in the discovery
  document follow the address of the request, so pods can use the in-cluster
  Service while the issuer stays the public one.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list statefulsets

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
  check-keycloak-issuer, check-keycloak-discovery, check-keycloak-https,
  install-keycloak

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
  docs/19-Keycloak-Installation.md
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
'@
Initialize-Tk @{ Name = 'check-keycloak-hostname'; Purpose = 'Check that Keycloak''s configured hostname matches the profile and that it is an https address.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Keycloak hostname check')
    Invoke-TkField @('Expected public address (profile)', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')")
    Invoke-TkShow @('Configured KC_HOSTNAME', 'tpl', '{{range .items}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "KC_HOSTNAME"}}{{.value}}{{end}}{{end}}{{end}}{{end}}', 'statefulsets', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkCheck @('KC_HOSTNAME is the profile''s address', 'eq', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')", '8', 'Keycloak announces another address than the one users and applications use. Tokens then carry an issuer nobody expects.', 'install-keycloak check-keycloak-issuer', 'tpl', '{{range .items}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "KC_HOSTNAME"}}{{.value}}{{end}}{{end}}{{end}}{{end}}', 'statefulsets', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkCheck @('Proxy headers are trusted (KC_PROXY_HEADERS is set)', 'nonempty', '', '8', 'Behind the Istio gateway Keycloak must read the X-Forwarded-* headers to know the original scheme and address.', 'install-keycloak', 'tpl', '{{range .items}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "KC_PROXY_HEADERS"}}{{.value}}{{end}}{{end}}{{end}}{{end}}', 'statefulsets', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkShow @('Back-channel addresses follow the request (KC_HOSTNAME_BACKCHANNEL_DYNAMIC)', 'tpl', '{{range .items}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "KC_HOSTNAME_BACKCHANNEL_DYNAMIC"}}{{.value}}{{end}}{{end}}{{end}}{{end}}', 'statefulsets', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkWcheck @('A route for the host exists at the gateway', 'nonempty', '', '6', 'No VirtualService names the Keycloak host: browsers cannot reach it.', 'install-istio-routing check-gateway-routes', 'grep', "^$(Get-TkVal 'CFG.KEYCLOAK_HOST')`$", 'ctpl', '{{range .items}}{{range .spec.hosts}}{{.}}{{"\n"}}{{end}}{{end}}', 'virtualservices.networking.istio.io', '--all-namespaces')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
