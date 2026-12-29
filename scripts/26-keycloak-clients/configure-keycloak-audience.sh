#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# configure-keycloak-audience.sh - Make a client's tokens name an API as their audience (adds an audience mapper).
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : ./configure-keycloak-audience.sh --help
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='configure-keycloak-audience'
TK_PURPOSE='Make a client'\''s tokens name an API as their audience (adds an audience mapper).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  configure-keycloak-audience  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Make a client's tokens name an API as their audience (adds an audience
  mapper).

SIMPLE EXPLANATION
  The audience is the 'valid for' line on a ticket. A cinema ticket does not
  open the swimming pool even though the same company sells both. An API
  that checks the audience refuses tokens that were issued for some other
  API.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-keycloak-audience.sh --client VALUE --audience VALUE [OPTIONS]
  Windows       configure-keycloak-audience.bat --client VALUE --audience VALUE [OPTIONS]
  PowerShell    .\configure-keycloak-audience.ps1 --client VALUE --audience VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID
  --audience VALUE      Client ID of the API the tokens are meant for

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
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
    ./configure-keycloak-audience.sh --client java-web-client --audience java-api-server --dry-run
    ./configure-keycloak-audience.sh --client java-service-client --audience java-api-server
  Windows
    configure-keycloak-audience.bat --client java-web-client --audience java-api-server --dry-run
    configure-keycloak-audience.bat --client java-service-client --audience java-api-server

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  Keycloak has no dry run: --dry-run prints the command that WOULD run and
  changes nothing.
  Without an audience mapper Keycloak sets aud to 'account' only, and an API
  that validates the audience answers 401.
  The API side: Spring (APP_OIDC_AUDIENCE in this toolkit) and Istio
  RequestAuthentication (--audience) must expect the same value.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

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
  create-keycloak-protocol-mapper, create-request-authentication,
  decode-jwt, diagnose-jwt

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
tk_arg audience value '' 'name' 1 'Client ID of the API the tokens are meant for'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_mapper_audience <<'TK_BLOCK_EOF' || true
{
  "name": %{name|q},
  "protocol": "openid-connect",
  "protocolMapper": "oidc-audience-mapper",
  "config": {
    "included.client.audience": %{audience|q},
    "access.token.claim": "true",
    "id.token.claim": "false"
  }
}
TK_BLOCK_EOF
TPL_mapper_audience="${TPL_mapper_audience%$'\n'}"

main() {
  OPT_NAME="audience-${OPT_AUDIENCE}"
  OPT_CID="$(tk_get fn tk_kc "$(tk_value 'NS')" id clients "${OPT_REALM}" "${OPT_CLIENT}")" || exit $?
  if ! tk_ok fn tk_kc "$(tk_value 'NS')" id clients "${OPT_REALM}" "${OPT_AUDIENCE}"; then
    tk_warn "No client named ${OPT_AUDIENCE} exists in realm ${OPT_REALM}. The audience is added anyway, but check the spelling: APIs compare it exactly."
  fi
  OPT_HAVE="$(tk_get_try grep "^${OPT_NAME}\$" fn tk_kc_table "$(tk_value 'NS')" name "clients/${OPT_CID}/protocol-mappers/models" -r "${OPT_REALM}")"
  if [ -n "${OPT_HAVE}" ]; then
    tk_note "Client ${OPT_CLIENT} already adds the audience ${OPT_AUDIENCE}. Nothing was changed."
  else
    tk_render_to "$(tk_value 'TMP')/mapper.json" "${TPL_mapper_audience}"
    tk_kc_file "$(tk_value 'NS')" "$(tk_value 'TMP')/mapper.json" create "clients/${OPT_CID}/protocol-mappers/models" -r "${OPT_REALM}" -f -
    if [ -z "${OPT_DRY_RUN}" ]; then
      tk_note "Tokens issued to ${OPT_CLIENT} will now contain aud: ${OPT_AUDIENCE}. Verify with get-access-token and decode-jwt."
    fi
  fi
}

tk_run main
