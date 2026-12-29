# =============================================================================
# install-oauth2-proxy.ps1 - Install OAuth2 Proxy, the sign-in helper for the gateway (Option B), wired to the Keycloak realm.
#
# Category  : 31-sso (Single Sign-On)
# Operation : CHANGE (modifies resources)
# Help      : .\install-oauth2-proxy.ps1 --help   (or install-oauth2-proxy.bat /?)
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
  install-oauth2-proxy  (version 1.0.0, category 31-sso)

PURPOSE
  Install OAuth2 Proxy, the sign-in helper for the gateway (Option B), wired
  to the Keycloak realm.

SIMPLE EXPLANATION
  Some rooms of the school have no teacher at the door to check passes. So a
  hall monitor is placed at the main entrance: whoever has no pass is walked
  to the front office (Keycloak) first. OAuth2 Proxy is that hall monitor.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-oauth2-proxy.sh [OPTIONS]
  Windows       install-oauth2-proxy.bat [OPTIONS]
  PowerShell    .\install-oauth2-proxy.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --cookie-domain VALUE Domain of the session cookie (default: the parent
                        domain of APPLICATION_HOST, for example demo.local)
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --no-wait             Return right away instead of waiting for readiness
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./install-oauth2-proxy.sh --dry-run
    ./install-oauth2-proxy.sh
    ./install-oauth2-proxy.sh --cookie-domain demo.local
  Windows
    install-oauth2-proxy.bat --dry-run
    install-oauth2-proxy.bat
    install-oauth2-proxy.bat --cookie-domain demo.local

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm upgrade --install <pinned oauth2_proxy chart from config/versions.yaml> --wait
  --set=extraArgs.oidc-issuer-url=<issuer> --set-string=extraArgs.skip-oidc-discovery=true
  --set=extraArgs.login-url=<issuer>/protocol/openid-connect/auth
  --set=extraArgs.redeem-url=<internal>/protocol/openid-connect/token
  --set=extraArgs.oidc-jwks-url=<internal>/protocol/openid-connect/certs
  --set=extraArgs.cookie-domain=.<cookie-domain> --set=extraArgs.whitelist-domain=.<cookie-domain>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Chart oauth2-proxy ${VER.oauth2_proxy.chart_version} (pinned in
  config/versions.yaml), values in config/values/oauth2_proxy.yaml.
  The browser is sent to Keycloak's public address; the proxy itself fetches
  tokens and keys over the cluster-internal address.
  Sign-in uses the Authorization Code flow with PKCE (S256). The session
  cookie is Secure, HttpOnly and SameSite=Lax.
  The proxy is not exposed by itself. It is reached through the gateway only
  (configure-gateway-authentication).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-oauth2-proxy-secret, configure-external-authorization,
  configure-gateway-authentication, create-keycloak-client,
  get-oauth2-proxy-status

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
Initialize-Tk @{ Name = 'install-oauth2-proxy'; Purpose = 'Install OAuth2 Proxy, the sign-in helper for the gateway (Option B), wired to the Keycloak realm.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'cookie-domain' 'value' '' 'str' 0 'Domain of the session cookie (default: the parent domain of APPLICATION_HOST, for example demo.local)'
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'no-wait' 'flag' '' '' 0 'Return right away instead of waiting for readiness'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkNeedSecret @('oauth2-proxy-oidc', 'Create it first: create-oauth2-proxy-secret')
    if (-not $Opt['cookie-domain']) {
        $Opt['cookie-domain'] = Get-TkValue @('fn', 'tk_parent_domain', "$(Get-TkVal 'CFG.APPLICATION_HOST')")
    }
    $Opt['issuer'] = "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])"
    $Opt['internal'] = "http://keycloak.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):8080/realms/$($Opt['realm'])"
    Invoke-TkHelmComponent @('oauth2_proxy', "--set=extraArgs.oidc-issuer-url=$($Opt['issuer'])", '--set-string=extraArgs.skip-oidc-discovery=true', "--set=extraArgs.login-url=$($Opt['issuer'])/protocol/openid-connect/auth", "--set=extraArgs.redeem-url=$($Opt['internal'])/protocol/openid-connect/token", "--set=extraArgs.oidc-jwks-url=$($Opt['internal'])/protocol/openid-connect/certs", "--set=extraArgs.cookie-domain=.$($Opt['cookie-domain'])", "--set=extraArgs.whitelist-domain=.$($Opt['cookie-domain'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Installed. The proxy needs a Keycloak client: create-keycloak-client --client oauth2-proxy --type confidential --secret-name oauth2-proxy-oidc --redirect-uri https://HOST/oauth2/callback (one redirect address per protected host).')
        Invoke-TkNote @('Next: configure-external-authorization, then configure-gateway-authentication --host HOST --service SERVICE.')
    }
}

Start-Tk { Invoke-Main }
