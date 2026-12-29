# =============================================================================
# configure-oidc-resource-server.ps1 - Let the service mesh check access tokens for the API in addition to the application (an Istio RequestAuthentication).
#
# Category  : 31-sso (Single Sign-On)
# Operation : CHANGE (modifies resources)
# Help      : .\configure-oidc-resource-server.ps1 --help   (or configure-oidc-resource-server.bat /?)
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
  configure-oidc-resource-server  (version 1.0.0, category 31-sso)

PURPOSE
  Let the service mesh check access tokens for the API in addition to the
  application (an Istio RequestAuthentication).

SIMPLE EXPLANATION
  The API already has its own guard who checks every badge. This adds a
  second guard at the hallway door (the sidecar) who turns away forged
  badges before they even reach the room. Two locks: if one is
  misconfigured, the other still holds.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-oidc-resource-server.sh [OPTIONS]
  Windows       configure-oidc-resource-server.bat [OPTIONS]
  PowerShell    .\configure-oidc-resource-server.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --app VALUE           Application (resource server) whose requests carry
                        tokens [default: java-api-server]
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./configure-oidc-resource-server.sh --namespace demo --dry-run
    ./configure-oidc-resource-server.sh --namespace demo
  Windows
    configure-oidc-resource-server.bat --namespace demo --dry-run
    configure-oidc-resource-server.bat --namespace demo

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition requestauthentications.security.istio.io -o name
  toolkit script: create-request-authentication --namespace <ns> --name <app>-jwt --app <app>
  --realm <realm> --audience <app>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  A RequestAuthentication only CHECKS tokens. It is not a login and never
  shows a sign-in page.
  The application keeps validating tokens itself; the mesh check is an extra
  layer.
  The issuer must match the tokens character by character
  (check-oidc-issuer).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-request-authentication, allow-keycloak-jwks, allow-jwt-role,
  install-istio-security, check-oidc-issuer, check-jwks,
  test-api-authentication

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
Initialize-Tk @{ Name = 'configure-oidc-resource-server'; Purpose = 'Let the service mesh check access tokens for the API in addition to the application (an Istio RequestAuthentication).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'app' 'value' 'java-api-server' 'k8sname' 0 'Application (resource server) whose requests carry tokens'
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('k', 'get', 'customresourcedefinition', 'requestauthentications.security.istio.io', '-o', 'name'))) {
        Invoke-TkNote @("Istio is not installed. Nothing to configure: $($Opt['app']) validates every token itself (signature, issuer, audience, expiry, roles).")
    } else {
        Invoke-TkCall @('create-request-authentication', '--namespace', "$(Get-TkVal 'NS')", '--name', "$($Opt['app'])-jwt", '--app', "$($Opt['app'])", '--realm', "$($Opt['realm'])", '--audience', "$($Opt['app'])")
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @("The sidecar of $($Opt['app']) now refuses requests with a forged or expired token (401). Requests WITHOUT a token still pass the mesh: add a rule that requires one (allow-jwt-principal, allow-jwt-role) or install the security chart (install-istio-security --stage jwt).")
            Invoke-TkNote @("istiod must be able to download Keycloak's keys: allow-keycloak-jwks, then check-jwks --namespace $(Get-TkVal 'NS').")
        }
    }
}

Start-Tk { Invoke-Main }
