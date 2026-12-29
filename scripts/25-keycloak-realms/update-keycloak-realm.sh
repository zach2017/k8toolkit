#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# update-keycloak-realm.sh - Change settings of a realm, given as NAME=VALUE pairs.
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : CHANGE (modifies resources)
# Help      : ./update-keycloak-realm.sh --help
#
# Generated from registry/25-keycloak-realms.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='update-keycloak-realm'
TK_PURPOSE='Change settings of a realm, given as NAME=VALUE pairs.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  update-keycloak-realm  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Change settings of a realm, given as NAME=VALUE pairs.

SIMPLE EXPLANATION
  Token lifetimes are a trade-off like the validity of a visitor badge:
  short badges limit the damage when one is stolen, but people must fetch
  new ones more often (the refresh token does that quietly).

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-keycloak-realm.sh --set VALUE [OPTIONS]
  Windows       update-keycloak-realm.bat --set VALUE [OPTIONS]
  PowerShell    .\update-keycloak-realm.ps1 --set VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --set VALUE           Setting to change as NAME=VALUE, for example
                        accessTokenLifespan=300 (repeatable)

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
    ./update-keycloak-realm.sh --set accessTokenLifespan=300 --set ssoSessionIdleTimeout=1800 --dry-run
    ./update-keycloak-realm.sh --set bruteForceProtected=true --set revokeRefreshToken=true --set refreshTokenMaxReuse=0
  Windows
    update-keycloak-realm.bat --set accessTokenLifespan=300 --set ssoSessionIdleTimeout=1800 --dry-run
    update-keycloak-realm.bat --set bruteForceProtected=true --set revokeRefreshToken=true --set refreshTokenMaxReuse=0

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
  Useful settings: accessTokenLifespan (seconds; 300 is common),
  ssoSessionIdleTimeout, ssoSessionMaxLifespan, revokeRefreshToken=true with
  refreshTokenMaxReuse=0 (a refresh token works once),
  bruteForceProtected=true.
  Only the settings you name are changed. The demonstration chart overwrites
  realm settings only with --update-realm-settings.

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
  describe-keycloak-realm, upgrade-keycloak-realm, get-keycloak-sessions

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
  https://www.keycloak.org/docs/latest/server_admin/#admin-cli
  https://www.keycloak.org/docs/latest/server_admin/#configuring-realms
  https://www.keycloak.org/server/importExport
============================================================
TK_HELP_EOF

tk_begin
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg set multi '' 'kv' 1 'Setting to change as NAME=VALUE, for example accessTokenLifespan=300 (repeatable)'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_realm_update <<'TK_BLOCK_EOF' || true
{
  "%{k}": %{v|q}, #*set
  "realm": %{realm|q}
}
TK_BLOCK_EOF
TPL_realm_update="${TPL_realm_update%$'\n'}"

main() {
  tk_render_to "$(tk_value 'TMP')/realm-update.json" "${TPL_realm_update}"
  tk_kc_file "$(tk_value 'NS')" "$(tk_value 'TMP')/realm-update.json" update "realms/${OPT_REALM}" -m -f -
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Realm ${OPT_REALM} was updated. Show the result with describe-keycloak-realm."
  fi
}

tk_run main
