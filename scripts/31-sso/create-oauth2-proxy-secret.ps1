# =============================================================================
# create-oauth2-proxy-secret.ps1 - Create the Secret OAuth2 Proxy needs - client id, client secret and a random cookie secret (Option B).
#
# Category  : 31-sso (Single Sign-On)
# Operation : CHANGE (modifies resources)
# Help      : .\create-oauth2-proxy-secret.ps1 --help   (or create-oauth2-proxy-secret.bat /?)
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
  create-oauth2-proxy-secret  (version 1.0.0, category 31-sso)

PURPOSE
  Create the Secret OAuth2 Proxy needs - client id, client secret and a
  random cookie secret (Option B).

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  creates new sign-on flows from the options you give it.

WHEN TO USE
  - You need a new sign-on flow.

USAGE
  Linux/macOS   ./create-oauth2-proxy-secret.sh [OPTIONS]
  Windows       create-oauth2-proxy-secret.bat [OPTIONS]
  PowerShell    .\create-oauth2-proxy-secret.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --client VALUE        Keycloak client the proxy signs in with [default:
                        oauth2-proxy]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./create-oauth2-proxy-secret.sh --dry-run
    ./create-oauth2-proxy-secret.sh
  Windows
    create-oauth2-proxy-secret.bat --dry-run
    create-oauth2-proxy-secret.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: create-keycloak-client-secret --client <client> --name oauth2-proxy-oidc
  --app-namespace <ns> --namespace <ns>
  kubectl get secret oauth2-proxy-oidc -o go-template=<fields>
  toolkit script: rotate-secret --name oauth2-proxy-oidc --key cookie-secret --generate 32
  --namespace <ns>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The cookie secret encrypts the session cookie of the proxy. It is
  generated in the cluster and never shown.
  The Keycloak client itself is created by install-oauth2-proxy's
  instructions (create-keycloak-client).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-oauth2-proxy, create-keycloak-client, rotate-secret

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
Initialize-Tk @{ Name = 'create-oauth2-proxy-secret'; Purpose = 'Create the Secret OAuth2 Proxy needs - client id, client secret and a random cookie secret (Option B).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'client' 'value' 'oauth2-proxy' 'name' 0 'Keycloak client the proxy signs in with'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkCall @('create-keycloak-client-secret', '--client', "$($Opt['client'])", '--name', 'oauth2-proxy-oidc', '--app-namespace', "$(Get-TkVal 'NS')", '--namespace', "$(Get-TkVal 'NS')")
    if ($Opt['dry-run']) {
        Invoke-TkNote @('PREVIEW: a random cookie secret (32 characters) would be added to Secret oauth2-proxy-oidc when it is missing.')
    } else {
        $Opt['has'] = Get-TkValueTry @('tpl', '{{with .data}}{{index . "cookie-secret"}}{{end}}', 'secret', 'oauth2-proxy-oidc')
        if ($Opt['has']) {
            Invoke-TkNote @('Secret oauth2-proxy-oidc already has a cookie secret; it is kept (replacing it would sign every user out).')
        } else {
            Invoke-TkCall @('rotate-secret', '--name', 'oauth2-proxy-oidc', '--key', 'cookie-secret', '--generate', '32', '--namespace', "$(Get-TkVal 'NS')")
        }
    }
}

Start-Tk { Invoke-Main }
