#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# reset-keycloak-password.sh - Set a new password for a user (from a protected file, a Kubernetes Secret or a hidden prompt).
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : CHANGE (modifies resources)
# Help      : ./reset-keycloak-password.sh --help
#
# Generated from registry/27-keycloak-users.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='reset-keycloak-password'
TK_PURPOSE='Set a new password for a user (from a protected file, a Kubernetes Secret or a hidden prompt).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  reset-keycloak-password  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  Set a new password for a user (from a protected file, a Kubernetes Secret
  or a hidden prompt).

SIMPLE EXPLANATION
  A Keycloak user is like one entry in the staff register: a name, a way to
  prove identity, and the roles that person holds. This script replaces a
  credential with a new one.

WHEN TO USE
  - A password was forgotten or may have leaked.

USAGE
  Linux/macOS   ./reset-keycloak-password.sh --username VALUE [OPTIONS]
  Windows       reset-keycloak-password.bat --username VALUE [OPTIONS]
  PowerShell    .\reset-keycloak-password.ps1 --username VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --username VALUE      User name

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --password-file VALUE File that holds the password (first line). Without
                        it, and without --from-secret, you are asked at a
                        hidden prompt
  --from-secret VALUE   Take the password from this Kubernetes Secret in the
                        Keycloak namespace (key: the user name, or
                        --secret-key)
  --secret-key VALUE    Key inside that Secret (default: the user name)
  --temporary           The user must choose a new password at the next
                        sign-in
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
    ./reset-keycloak-password.sh --username user1 --from-secret keycloak-demo-users --dry-run
    ./reset-keycloak-password.sh --username user1 --from-secret keycloak-demo-users
    ./reset-keycloak-password.sh --username maria --password-file ./secrets/maria-password.txt --temporary
  Windows
    reset-keycloak-password.bat --username user1 --from-secret keycloak-demo-users --dry-run
    reset-keycloak-password.bat --username user1 --from-secret keycloak-demo-users
    reset-keycloak-password.bat --username maria --password-file .\secrets/maria-password.txt --temporary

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
  The password is read from the file, the Secret or the hidden prompt and
  sent to the pod on standard input. It never appears in output, in logs or
  on a command line.
  To re-initialise a demonstration password:
  create-keycloak-demo-users-secret --user NAME --force, then this script
  with --from-secret keycloak-demo-users.
  The realm's password policy applies; Keycloak says so when it refuses a
  password.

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
  create-keycloak-demo-users-secret, logout-keycloak-user,
  get-keycloak-user, export-demo-user-credentials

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
tk_arg password-file value '' 'file' 0 'File that holds the password (first line). Without it, and without --from-secret, you are asked at a hidden prompt'
tk_arg from-secret value '' 'k8sname' 0 'Take the password from this Kubernetes Secret in the Keycloak namespace (key: the user name, or --secret-key)'
tk_arg secret-key value '' 'str' 0 'Key inside that Secret (default: the user name)'
tk_arg temporary flag '' '' 0 'The user must choose a new password at the next sign-in'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a
  [ -z "${OPT_SECRET_KEY}" ] && OPT_SECRET_KEY="${OPT_USERNAME}"
  OPT_REF=''
  if [ -n "${OPT_FROM_SECRET}" ]; then
    OPT_REF="$(tk_value 'NS')/${OPT_FROM_SECRET}"
  fi
  if ! tk_ok fn tk_kc "$(tk_value 'NS')" id users "${OPT_REALM}" "${OPT_USERNAME}"; then
    tk_fail 6 "User ${OPT_USERNAME} was not found in realm ${OPT_REALM}."
  fi
  a=("$(tk_value 'NS')" "${OPT_PASSWORD_FILE}" "${OPT_REF}" "${OPT_SECRET_KEY}" set-password "${OPT_REALM}" "${OPT_USERNAME}")
  [ -n "${OPT_TEMPORARY}" ] && a+=(temporary)
  tk_kc_secret "${a[@]}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "The password of ${OPT_USERNAME} was set. Existing sessions stay signed in; end them with logout-keycloak-user if the old password was exposed."
  fi
}

tk_run main
