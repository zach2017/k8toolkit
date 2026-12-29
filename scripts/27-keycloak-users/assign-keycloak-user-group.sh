#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# assign-keycloak-user-group.sh - Add a user to groups.
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : CHANGE (modifies resources)
# Help      : ./assign-keycloak-user-group.sh --help
#
# Generated from registry/27-keycloak-users.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='assign-keycloak-user-group'
TK_PURPOSE='Add a user to groups.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  assign-keycloak-user-group  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  Add a user to groups.

SIMPLE EXPLANATION
  A Keycloak user is like one entry in the staff register: a name, a way to
  prove identity, and the roles that person holds. This script gives a role
  or membership to a user or group.

WHEN TO USE
  - Someone needs more access.

USAGE
  Linux/macOS   ./assign-keycloak-user-group.sh --username VALUE --group VALUE [OPTIONS]
  Windows       assign-keycloak-user-group.bat --username VALUE --group VALUE [OPTIONS]
  PowerShell    .\assign-keycloak-user-group.ps1 --username VALUE --group VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --username VALUE      User name
  --group VALUE         Group to join (repeatable)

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
    ./assign-keycloak-user-group.sh --username user1 --group developers --dry-run
    ./assign-keycloak-user-group.sh --username user1 --group developers
  Windows
    assign-keycloak-user-group.bat --username user1 --group developers --dry-run
    assign-keycloak-user-group.bat --username user1 --group developers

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
  Changes to roles and groups show up in the user's NEXT token: after
  signing in again, or when the application refreshes the token.
  The member gets every role of the group and, with the groups mapper, the
  group name in the token's 'groups' claim.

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
  get-keycloak-user, list-keycloak-groups, assign-keycloak-group-role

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
  https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-users_server_administration_guide
  https://www.keycloak.org/docs/latest/server_admin/#managing-user-sessions
============================================================
TK_HELP_EOF

tk_begin
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg username value '' 'name' 1 'User name'
tk_arg group multi '' 'name' 1 'Group to join (repeatable)'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local _i _k _v
  OPT_UID="$(tk_get fn tk_kc "$(tk_value 'NS')" id users "${OPT_REALM}" "${OPT_USERNAME}")" || exit $?
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    OPT_GID="$(tk_get fn tk_kc "$(tk_value 'NS')" id groups "${OPT_REALM}" "${_i}")" || exit $?
    tk_kc_run "$(tk_value 'NS')" update "users/${OPT_UID}/groups/${OPT_GID}" -r "${OPT_REALM}" -s "realm=${OPT_REALM}" -s "userId=${OPT_UID}" -s "groupId=${OPT_GID}" -n
  done < <(tk_items "${OPT_GROUP}")
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "User ${OPT_USERNAME} is now a member of the group(s)."
  fi
}

tk_run main
