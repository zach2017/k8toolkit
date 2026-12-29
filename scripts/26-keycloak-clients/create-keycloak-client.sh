#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-keycloak-client.sh - Create a client of one of four safe types - web (code flow with PKCE), service (client credentials), api (resource server) or public (browser app with PKCE).
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : ./create-keycloak-client.sh --help
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-keycloak-client'
TK_PURPOSE='Create a client of one of four safe types - web (code flow with PKCE), service (client credentials), api (resource server) or public (browser app with PKCE).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-keycloak-client  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Create a client of one of four safe types - web (code flow with PKCE),
  service (client credentials), api (resource server) or public (browser app
  with PKCE).

SIMPLE EXPLANATION
  Registering a client is registering an application at the ID office: what
  it is called, whether it has its own password (secret), and to which
  address the office may send people back after checking them.

WHEN TO USE
  - You need a new Keycloak client.

USAGE
  Linux/macOS   ./create-keycloak-client.sh --client VALUE --type VALUE [OPTIONS]
  Windows       create-keycloak-client.bat --client VALUE --type VALUE [OPTIONS]
  PowerShell    .\create-keycloak-client.ps1 --client VALUE --type VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID
  --type VALUE          web: confidential, users sign in; service: signs in
                        as itself; api: only checks tokens; public: browser
                        or mobile app without a secret

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --redirect-uri VALUE  Exact address Keycloak may send users back to after
                        sign-in (repeatable; web and public)
  --web-origin VALUE    Origin allowed to call Keycloak from browser code
                        (repeatable)
  --post-logout-uri VALUE
                        Address users may be sent to after sign-out
  --root-url VALUE      Base address of the application
  --secret-name VALUE   Kubernetes Secret with the client secret (default:
                        CLIENT-oidc; web and service)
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
    ./create-keycloak-client.sh --client shop-web --type web --redirect-uri https://shop.demo.local/login/oauth2/code/keycloak --web-origin https://shop.demo.local --dry-run
    ./create-keycloak-client.sh --client shop-batch --type service
    ./create-keycloak-client.sh --client shop-api --type api
  Windows
    create-keycloak-client.bat --client shop-web --type web --redirect-uri https://shop.demo.local/login/oauth2/code/keycloak --web-origin https://shop.demo.local --dry-run
    create-keycloak-client.bat --client shop-batch --type service
    create-keycloak-client.bat --client shop-api --type api

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <secret-name> -o name

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  Keycloak has no dry run: --dry-run prints the command that WOULD run and
  changes nothing.
  web: Authorization Code flow with PKCE (S256) and a client secret. public:
  the same flow without a secret, for code that runs in the browser.
  service: Client Credentials - the application signs in as itself. api: a
  resource server that only validates tokens and never asks for one.
  Never enabled here: the password grant (the application would see users'
  passwords) and the implicit flow (tokens in the address bar).
  The redirect URI must match EXACTLY what the application sends; Spring
  Security uses BASE-URL/login/oauth2/code/REGISTRATION-ID.
  The client secret is read from the Kubernetes Secret and sent to the pod
  on standard input. It never appears in output, in logs or on a command
  line.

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
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-keycloak-client-secret, list-keycloak-clients,
  describe-keycloak-client, configure-keycloak-audience,
  configure-keycloak-redirect-uri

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
  docs/20-Keycloak-Realm-Configuration.md
  https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-clients_server_administration_guide
  https://www.keycloak.org/docs/latest/server_admin/#_protocol-mappers
  https://datatracker.ietf.org/doc/html/rfc7636
  https://datatracker.ietf.org/doc/html/rfc9700
============================================================
TK_HELP_EOF

tk_begin
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg client value '' 'name' 1 'Client ID'
tk_arg type value '' 'enum:web,service,api,public' 1 'web: confidential, users sign in; service: signs in as itself; api: only checks tokens; public: browser or mobile app without a secret'
tk_arg redirect-uri multi '' 'url' 0 'Exact address Keycloak may send users back to after sign-in (repeatable; web and public)'
tk_arg web-origin multi '' 'url' 0 'Origin allowed to call Keycloak from browser code (repeatable)'
tk_arg post-logout-uri value '' 'url' 0 'Address users may be sent to after sign-out'
tk_arg root-url value '' 'url' 0 'Base address of the application'
tk_arg secret-name value '' 'k8sname' 0 'Kubernetes Secret with the client secret (default: CLIENT-oidc; web and service)'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_client_json <<'TK_BLOCK_EOF' || true
{
  "clientId": %{client|q},
  "name": %{client|q},
  "enabled": true,
  "protocol": "openid-connect",
  "publicClient": %{f-public},
  "bearerOnly": false,
  "standardFlowEnabled": %{f-standard},
  "implicitFlowEnabled": false,
  "directAccessGrantsEnabled": false,
  "serviceAccountsEnabled": %{f-service},
  "frontchannelLogout": true,
  "rootUrl": %{root-url|q}, #?root-url
  "redirectUris": [ #?redirect-uri
    %{item|q}, #*redirect-uri
    %{last-redirect|q} #?redirect-uri
  ], #?redirect-uri
  "redirectUris": [], #?!redirect-uri
  "webOrigins": [ #?web-origin
    %{item|q}, #*web-origin
    %{last-origin|q} #?web-origin
  ], #?web-origin
  "webOrigins": [], #?!web-origin
  "attributes": {
    "pkce.code.challenge.method": "S256", #?pkce
    "post.logout.redirect.uris": %{post-logout-uri|q}, #?post-logout-uri
    "oauth2.device.authorization.grant.enabled": "false"
  }
}
TK_BLOCK_EOF
TPL_client_json="${TPL_client_json%$'\n'}"

main() {
  local _i _k _v
  [ -z "${OPT_SECRET_NAME}" ] && OPT_SECRET_NAME="${OPT_CLIENT}-oidc"
  OPT_F_PUBLIC=false
  OPT_F_STANDARD=false
  OPT_F_SERVICE=false
  OPT_PKCE=''
  OPT_LAST_REDIRECT=''
  OPT_LAST_ORIGIN=''
  if [ "${OPT_TYPE}" = web ]; then
    OPT_F_STANDARD=true
    OPT_PKCE=true
  fi
  if [ "${OPT_TYPE}" = public ]; then
    OPT_F_PUBLIC=true
    OPT_F_STANDARD=true
    OPT_PKCE=true
  fi
  if [ "${OPT_TYPE}" = service ]; then
    OPT_F_SERVICE=true
  fi
  if [ "${OPT_TYPE}" = web ] || [ "${OPT_TYPE}" = public ]; then
    if [ -z "${OPT_REDIRECT_URI}" ]; then
      tk_fail 2 "A ${OPT_TYPE} client needs at least one --redirect-uri (the exact address users return to after sign-in)."
    fi
  else
    if [ -n "${OPT_REDIRECT_URI}" ]; then
      tk_fail 2 "A ${OPT_TYPE} client never sends users to a sign-in page, so it has no redirect URI."
    fi
  fi
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    case "$_i" in *'*'*) tk_die 2 "Wildcard redirect URIs are refused (${_i}). Give the exact address, for example https://app.demo.local/login/oauth2/code/keycloak" ;; esac
    OPT_LAST_REDIRECT="${_i}"
  done < <(tk_items "${OPT_REDIRECT_URI}")
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    case "$_i" in *'*'*) tk_die 2 "Wildcard web origins are refused (${_i})." ;; esac
    OPT_LAST_ORIGIN="${_i}"
  done < <(tk_items "${OPT_WEB_ORIGIN}")
  if tk_ok fn tk_kc "$(tk_value 'NS')" id clients "${OPT_REALM}" "${OPT_CLIENT}"; then
    tk_note "Client ${OPT_CLIENT} already exists in realm ${OPT_REALM}. Nothing was changed (use update-keycloak-client or configure-keycloak-redirect-uri)."
  else
    if [ "${OPT_TYPE}" = web ] || [ "${OPT_TYPE}" = service ]; then
      if ! tk_ok kn get secret "${OPT_SECRET_NAME}" -o name; then
        tk_fail 6 "Secret ${OPT_SECRET_NAME} is missing in namespace $(tk_value 'NS'). Run create-keycloak-client-secret --client ${OPT_CLIENT} first: the client secret comes from there."
      fi
    fi
    tk_render_to "$(tk_value 'TMP')/client.json" "${TPL_client_json}"
    tk_kc_file "$(tk_value 'NS')" "$(tk_value 'TMP')/client.json" create clients -r "${OPT_REALM}" -f -
    if [ "${OPT_TYPE}" = web ] || [ "${OPT_TYPE}" = service ]; then
      tk_kc_secret "$(tk_value 'NS')" '' "$(tk_value 'NS')/${OPT_SECRET_NAME}" client-secret set-client-secret "${OPT_REALM}" "${OPT_CLIENT}"
    fi
    if [ -z "${OPT_DRY_RUN}" ]; then
      tk_note "Client ${OPT_CLIENT} (${OPT_TYPE}) was created in realm ${OPT_REALM}."
    fi
  fi
}

tk_run main
