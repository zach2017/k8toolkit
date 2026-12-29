#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# install-oauth2-proxy.sh - Install OAuth2 Proxy, the sign-in helper for the gateway (Option B), wired to the Keycloak realm.
#
# Category  : 31-sso (Single Sign-On)
# Operation : CHANGE (modifies resources)
# Help      : ./install-oauth2-proxy.sh --help
#
# Generated from registry/31-sso.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='install-oauth2-proxy'
TK_PURPOSE='Install OAuth2 Proxy, the sign-in helper for the gateway (Option B), wired to the Keycloak realm.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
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
TK_HELP_EOF

tk_begin
tk_arg cookie-domain value '' 'str' 0 'Domain of the session cookie (default: the parent domain of APPLICATION_HOST, for example demo.local)'
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg no-wait flag '' '' 0 'Return right away instead of waiting for readiness'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg values multi '' 'file' 0 'Helm values file (repeatable)'
tk_arg chart-version value '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_need_secret oauth2-proxy-oidc 'Create it first: create-oauth2-proxy-secret'
  if [ -z "${OPT_COOKIE_DOMAIN}" ]; then
    OPT_COOKIE_DOMAIN="$(tk_get fn tk_parent_domain "$(tk_value 'CFG.APPLICATION_HOST')")" || exit $?
  fi
  OPT_ISSUER="https://$(tk_value 'CFG.KEYCLOAK_HOST')/realms/${OPT_REALM}"
  OPT_INTERNAL="http://keycloak.$(tk_value 'NS').svc.$(tk_value 'DOMAIN'):8080/realms/${OPT_REALM}"
  tk_helm_component oauth2_proxy "--set=extraArgs.oidc-issuer-url=${OPT_ISSUER}" --set-string=extraArgs.skip-oidc-discovery=true "--set=extraArgs.login-url=${OPT_ISSUER}/protocol/openid-connect/auth" "--set=extraArgs.redeem-url=${OPT_INTERNAL}/protocol/openid-connect/token" "--set=extraArgs.oidc-jwks-url=${OPT_INTERNAL}/protocol/openid-connect/certs" "--set=extraArgs.cookie-domain=.${OPT_COOKIE_DOMAIN}" "--set=extraArgs.whitelist-domain=.${OPT_COOKIE_DOMAIN}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Installed. The proxy needs a Keycloak client: create-keycloak-client --client oauth2-proxy --type confidential --secret-name oauth2-proxy-oidc --redirect-uri https://HOST/oauth2/callback (one redirect address per protected host).'
    tk_note 'Next: configure-external-authorization, then configure-gateway-authentication --host HOST --service SERVICE.'
  fi
}

tk_run main
