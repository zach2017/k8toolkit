# =============================================================================
# check-oidc-issuer.ps1 - Compare the issuer in three places - Keycloak, the applications and the mesh. They must be identical, character by character.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\check-oidc-issuer.ps1 --help   (or check-oidc-issuer.bat /?)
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
  check-oidc-issuer  (version 1.0.0, category 31-sso)

PURPOSE
  Compare the issuer in three places - Keycloak, the applications and the
  mesh. They must be identical, character by character.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  inspects the sign-on flows and tells you PASS or FAIL for each thing it
  looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-oidc-issuer.sh [OPTIONS]
  Windows       check-oidc-issuer.bat [OPTIONS]
  PowerShell    .\check-oidc-issuer.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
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
    ./check-oidc-issuer.sh --namespace demo
    ./check-oidc-issuer.sh --namespace demo --output json
  Windows
    check-oidc-issuer.bat --namespace demo
    check-oidc-issuer.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments -o go-template=<fields>
  kubectl get customresourcedefinition requestauthentications.security.istio.io -o name
  kubectl get requestauthentications.security.istio.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  http versus https, a trailing slash, another host name or another realm
  all make the issuer different.
  The issuer is the PUBLIC address even when applications fetch keys over an
  internal address.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
  get, list customresourcedefinition
  get, list requestauthentications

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
  check-oidc-discovery, check-oidc-audience, check-keycloak-issuer,
  diagnose-jwt, diagnose-401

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
Initialize-Tk @{ Name = 'check-oidc-issuer'; Purpose = 'Compare the issuer in three places - Keycloak, the applications and the mesh. They must be identical, character by character.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['kns'] = "$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')"
    $Opt['want'] = "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])"
    Invoke-TkReport @('Issuer check')
    Invoke-TkField @('Expected', "$($Opt['want'])")
    Invoke-TkCheck @('Keycloak issues tokens with the expected issuer', 'eq', "$($Opt['want'])", '8', 'Keycloak writes another issuer into its tokens. Its hostname setting (KC_HOSTNAME) decides the issuer.', 'check-keycloak-hostname check-oidc-discovery', 'fn', 'tk_kc', "$($Opt['kns'])", 'oidc', "$($Opt['realm'])", 'issuer')
    Invoke-TkEvidence @('Issuer configured in the applications (deployment: APP_OIDC_ISSUER_URI)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "APP_OIDC_ISSUER_URI"}}{{$n}}: {{.value}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'deployments')
    Invoke-TkWcheck @('No application expects another issuer', 'empty', '', '8', 'An application is configured with a different issuer and will refuse every token (401). Deploy it again (deploy-java-...) with the right KEYCLOAK_HOST and KEYCLOAK_REALM.', 'get-java-application-status', 'grepv', ": $($Opt['want'])`$", 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "APP_OIDC_ISSUER_URI"}}{{$n}}: {{.value}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'deployments')
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'requestauthentications.security.istio.io', '-o', 'name'))) {
        Invoke-TkEvidence @('Issuer accepted by the mesh (RequestAuthentication: issuer)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.jwtRules}}{{$n}}: {{.issuer}}{{"\n"}}{{end}}{{end}}', 'requestauthentications.security.istio.io')
        Invoke-TkWcheck @('No RequestAuthentication names another issuer', 'empty', '', '8', 'A RequestAuthentication in this namespace accepts a different issuer, so the sidecar answers 401 for real tokens.', 'create-request-authentication get-request-authentication', 'grepv', ": $($Opt['want'])`$", 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.jwtRules}}{{$n}}: {{.issuer}}{{"\n"}}{{end}}{{end}}', 'requestauthentications.security.istio.io')
    } else {
        Invoke-TkSkip @('Mesh', 'Istio is not installed')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
