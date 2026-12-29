#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# update-keycloak-client.sh - Change simple settings of a client, given as NAME=VALUE pairs.
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : ./update-keycloak-client.sh --help
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='update-keycloak-client'
TK_PURPOSE='Change simple settings of a client, given as NAME=VALUE pairs.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  update-keycloak-client  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Change simple settings of a client, given as NAME=VALUE pairs.

SIMPLE EXPLANATION
  A Keycloak client is like a department that has registered with the
  identification office so it may ask 'who is this person?'. This script
  changes existing Keycloak clients.

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-keycloak-client.sh --client VALUE --set VALUE [OPTIONS]
  Windows       update-keycloak-client.bat --client VALUE --set VALUE [OPTIONS]
  PowerShell    .\update-keycloak-client.ps1 --client VALUE --set VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID
  --set VALUE           Setting to change as NAME=VALUE, for example
                        enabled=false (repeatable)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --allow-password-grant
                        Permit directAccessGrantsEnabled=true (not
                        recommended)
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
    ./update-keycloak-client.sh --client java-web-client --set enabled=false --dry-run
    ./update-keycloak-client.sh --client java-web-client --set 'description=Demonstration web application'
  Windows
    update-keycloak-client.bat --client java-web-client --set enabled=false --dry-run
    update-keycloak-client.bat --client java-web-client --set 'description=Demonstration web application'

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
  Only simple text, number and true/false settings. Lists (redirect URIs)
  have their own script: configure-keycloak-redirect-uri.
  A client managed by the realm chart is set back to the chart's values by
  the next upgrade-keycloak-realm.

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
  describe-keycloak-client, configure-keycloak-redirect-uri,
  rotate-keycloak-client-secret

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
tk_arg set multi '' 'kv' 1 'Setting to change as NAME=VALUE, for example enabled=false (repeatable)'
tk_arg allow-password-grant flag '' '' 0 'Permit directAccessGrantsEnabled=true (not recommended)'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_client_update <<'TK_BLOCK_EOF' || true
{
  "%{k}": %{v|q}, #*set
  "clientId": %{client|q}
}
TK_BLOCK_EOF
TPL_client_update="${TPL_client_update%$'\n'}"

main() {
  local _i _k _v
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    if [ "${_k}" = secret ]; then
      tk_fail 2 'Do not set the secret here: it would appear on a command line. Use rotate-keycloak-client-secret or sync-keycloak-client-secret.'
    fi
    if [ "${_k}" = implicitFlowEnabled ] && [ "${_v}" = true ]; then
      tk_fail 2 'The implicit flow puts tokens into the browser address bar and is refused by this toolkit.'
    fi
    if [ "${_k}" = directAccessGrantsEnabled ] && [ "${_v}" = true ]; then
      if [ -z "${OPT_ALLOW_PASSWORD_GRANT}" ]; then
        tk_fail 2 'directAccessGrantsEnabled=true lets the application collect users'\'' passwords (deprecated password grant). Pass --allow-password-grant if you really need it for a legacy test.'
      fi
      tk_warn "Enabling the password grant for client ${OPT_CLIENT}. Applications then handle users' passwords directly."
    fi
  done < <(tk_items "${OPT_SET}")
  OPT_CID="$(tk_get fn tk_kc "$(tk_value 'NS')" id clients "${OPT_REALM}" "${OPT_CLIENT}")" || exit $?
  tk_render_to "$(tk_value 'TMP')/client-update.json" "${TPL_client_update}"
  tk_kc_file "$(tk_value 'NS')" "$(tk_value 'TMP')/client-update.json" update "clients/${OPT_CID}" -r "${OPT_REALM}" -m -f -
}

tk_run main
