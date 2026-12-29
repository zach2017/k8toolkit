#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-keycloak-protocol-mapper.sh - Add a protocol mapper to a client - a rule that writes a claim into its tokens (audience, realm roles or groups).
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : ./create-keycloak-protocol-mapper.sh --help
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-keycloak-protocol-mapper'
TK_PURPOSE='Add a protocol mapper to a client - a rule that writes a claim into its tokens (audience, realm roles or groups).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-keycloak-protocol-mapper  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Add a protocol mapper to a client - a rule that writes a claim into its
  tokens (audience, realm roles or groups).

SIMPLE EXPLANATION
  A mapper is a stamp rule at the ID office: 'on every pass for this
  application, also print the holder's departments'. Without the rule the
  information exists in Keycloak but never reaches the token.

WHEN TO USE
  - You need a new Keycloak client.

USAGE
  Linux/macOS   ./create-keycloak-protocol-mapper.sh --client VALUE --type VALUE [OPTIONS]
  Windows       create-keycloak-protocol-mapper.bat --client VALUE --type VALUE [OPTIONS]
  PowerShell    .\create-keycloak-protocol-mapper.ps1 --client VALUE --type VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID
  --type VALUE          What the mapper adds

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --name VALUE          Name of the mapper (default: derived from the type)
  --audience VALUE      audience: the client ID to add to the aud claim
  --claim VALUE         realm-roles and groups: name of the claim (defaults:
                        roles, groups)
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
    ./create-keycloak-protocol-mapper.sh --client java-web-client --type audience --audience java-api-server --dry-run
    ./create-keycloak-protocol-mapper.sh --client java-web-client --type realm-roles --claim roles
    ./create-keycloak-protocol-mapper.sh --client java-web-client --type groups
  Windows
    create-keycloak-protocol-mapper.bat --client java-web-client --type audience --audience java-api-server --dry-run
    create-keycloak-protocol-mapper.bat --client java-web-client --type realm-roles --claim roles
    create-keycloak-protocol-mapper.bat --client java-web-client --type groups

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
  audience: adds a client ID to the aud claim, so that an API can check the
  token was meant for it.
  realm-roles: writes the user's realm roles as a flat list claim (default
  name 'roles'). Spring Security and Istio rules in this toolkit read that
  claim. Keycloak's own nested claim realm_access.roles exists as well.
  groups: writes the names of the user's groups (without the leading slash)
  as the claim 'groups'.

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
  configure-keycloak-audience, describe-keycloak-client, decode-jwt,
  allow-jwt-role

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
tk_arg type value '' 'enum:audience,realm-roles,groups' 1 'What the mapper adds'
tk_arg name value '' 'name' 0 'Name of the mapper (default: derived from the type)'
tk_arg audience value '' 'name' 0 'audience: the client ID to add to the aud claim'
tk_arg claim value '' 'str' 0 'realm-roles and groups: name of the claim (defaults: roles, groups)'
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

IFS= read -r -d '' TPL_mapper_realm_roles <<'TK_BLOCK_EOF' || true
{
  "name": %{name|q},
  "protocol": "openid-connect",
  "protocolMapper": "oidc-usermodel-realm-role-mapper",
  "config": {
    "claim.name": %{claim|q},
    "jsonType.label": "String",
    "multivalued": "true",
    "access.token.claim": "true",
    "id.token.claim": "true",
    "userinfo.token.claim": "true"
  }
}
TK_BLOCK_EOF
TPL_mapper_realm_roles="${TPL_mapper_realm_roles%$'\n'}"

IFS= read -r -d '' TPL_mapper_groups <<'TK_BLOCK_EOF' || true
{
  "name": %{name|q},
  "protocol": "openid-connect",
  "protocolMapper": "oidc-group-membership-mapper",
  "config": {
    "claim.name": %{claim|q},
    "full.path": "false",
    "access.token.claim": "true",
    "id.token.claim": "true",
    "userinfo.token.claim": "true"
  }
}
TK_BLOCK_EOF
TPL_mapper_groups="${TPL_mapper_groups%$'\n'}"

main() {
  if [ "${OPT_TYPE}" = audience ]; then
    tk_require audience
    [ -z "${OPT_NAME}" ] && OPT_NAME="audience-${OPT_AUDIENCE}"
    OPT_TPLNAME=mapper-audience
  fi
  if [ "${OPT_TYPE}" = realm-roles ]; then
    [ -z "${OPT_CLAIM}" ] && OPT_CLAIM=roles
    [ -z "${OPT_NAME}" ] && OPT_NAME="realm-roles-${OPT_CLAIM}"
    OPT_TPLNAME=mapper-realm-roles
  fi
  if [ "${OPT_TYPE}" = groups ]; then
    [ -z "${OPT_CLAIM}" ] && OPT_CLAIM=groups
    [ -z "${OPT_NAME}" ] && OPT_NAME="groups-${OPT_CLAIM}"
    OPT_TPLNAME=mapper-groups
  fi
  OPT_CID="$(tk_get fn tk_kc "$(tk_value 'NS')" id clients "${OPT_REALM}" "${OPT_CLIENT}")" || exit $?
  OPT_HAVE="$(tk_get_try grep "^${OPT_NAME}\$" fn tk_kc_table "$(tk_value 'NS')" name "clients/${OPT_CID}/protocol-mappers/models" -r "${OPT_REALM}")"
  if [ -n "${OPT_HAVE}" ]; then
    tk_note "Mapper ${OPT_NAME} already exists on client ${OPT_CLIENT}. Nothing was changed."
  else
    if [ "${OPT_TYPE}" = audience ]; then
      tk_render_to "$(tk_value 'TMP')/mapper.json" "${TPL_mapper_audience}"
    fi
    if [ "${OPT_TYPE}" = realm-roles ]; then
      tk_render_to "$(tk_value 'TMP')/mapper.json" "${TPL_mapper_realm_roles}"
    fi
    if [ "${OPT_TYPE}" = groups ]; then
      tk_render_to "$(tk_value 'TMP')/mapper.json" "${TPL_mapper_groups}"
    fi
    tk_kc_file "$(tk_value 'NS')" "$(tk_value 'TMP')/mapper.json" create "clients/${OPT_CID}/protocol-mappers/models" -r "${OPT_REALM}" -f -
    if [ -z "${OPT_DRY_RUN}" ]; then
      tk_note "Mapper ${OPT_NAME} was added to client ${OPT_CLIENT}. It applies to tokens issued from now on."
    fi
  fi
}

tk_run main
