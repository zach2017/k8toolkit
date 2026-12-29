#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-keycloak-user.sh - Show one user - account state, groups and roles.
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : read-only
# Help      : ./get-keycloak-user.sh --help
#
# Generated from registry/27-keycloak-users.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-keycloak-user'
TK_PURPOSE='Show one user - account state, groups and roles.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-keycloak-user  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  Show one user - account state, groups and roles.

SIMPLE EXPLANATION
  A Keycloak user is like one entry in the staff register: a name, a way to
  prove identity, and the roles that person holds. This script reads the
  current Keycloak users and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current Keycloak users.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keycloak-user.sh --username VALUE [OPTIONS]
  Windows       get-keycloak-user.bat --username VALUE [OPTIONS]
  PowerShell    .\get-keycloak-user.ps1 --username VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --username VALUE      User name

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./get-keycloak-user.sh --username user1
    ./get-keycloak-user.sh --realm demorealm --username admin --output json
  Windows
    get-keycloak-user.bat --username user1
    get-keycloak-user.bat --realm demorealm --username admin --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  Roles 'in effect' are what the token will contain: roles given directly
  plus roles inherited from groups and composite roles.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version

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

RELATED SCRIPTS
  list-keycloak-users, assign-keycloak-user-role,
  assign-keycloak-user-group, get-keycloak-sessions, decode-jwt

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
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  OPT_UID="$(tk_get fn tk_kc "$(tk_value 'NS')" id users "${OPT_REALM}" "${OPT_USERNAME}")" || exit $?
  tk_report 'Keycloak user'
  tk_field Realm "${OPT_REALM}"
  tk_field 'User name' "${OPT_USERNAME}"
  tk_show 'Account (enabled, e-mail, name)' fn tk_kc_table "$(tk_value 'NS')" 'enabled,email,firstName,lastName' "users/${OPT_UID}" -r "${OPT_REALM}"
  tk_show Groups fn tk_kc_table "$(tk_value 'NS')" name "users/${OPT_UID}/groups" -r "${OPT_REALM}"
  tk_show 'Realm roles given directly' fn tk_kc "$(tk_value 'NS')" get-roles -r "${OPT_REALM}" --uusername "${OPT_USERNAME}" --fields name --format csv --noquotes
  tk_show 'Realm roles in effect (direct and through groups)' fn tk_kc "$(tk_value 'NS')" get-roles -r "${OPT_REALM}" --uusername "${OPT_USERNAME}" --effective --fields name --format csv --noquotes
  tk_stat 'Active sessions' sessions count fn tk_kc_table "$(tk_value 'NS')" id "users/${OPT_UID}/sessions" -r "${OPT_REALM}"
  tk_endreport
}

tk_run main
