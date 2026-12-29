#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# backup-keycloak.sh - Back up Keycloak - a dump of its database and an export of the realm configuration (without secrets).
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : ./backup-keycloak.sh --help
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='backup-keycloak'
TK_PURPOSE='Back up Keycloak - a dump of its database and an export of the realm configuration (without secrets).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  backup-keycloak  (version 1.0.0, category 24-keycloak)

PURPOSE
  Back up Keycloak - a dump of its database and an export of the realm
  configuration (without secrets).

SIMPLE EXPLANATION
  Two copies of the ID office: the filing cabinet itself (the database dump
  - complete, including secrets, the one you restore from) and a readable
  inventory of the rules (the realm export - no secrets, good for review and
  for rebuilding a test realm).

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-keycloak.sh [OPTIONS]
  Windows       backup-keycloak.bat [OPTIONS]
  PowerShell    .\backup-keycloak.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --output-dir VALUE    Folder for the backup files [default:
                        ./backups/keycloak]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./backup-keycloak.sh
    ./backup-keycloak.sh --realm demorealm --output-dir ./backups/keycloak-before-upgrade
  Windows
    backup-keycloak.bat
    backup-keycloak.bat --realm demorealm --output-dir .\backups/keycloak-before-upgrade

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: backup-postgresql --database keycloak --output-dir <output-dir>
  toolkit script: export-keycloak-realm --namespace <ns> --realm <realm> --output-dir
  <output-dir>/realm-<stamp>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Restore: restore-keycloak (the database dump). The realm export alone
  cannot restore users' passwords or client secrets.
  Take a backup before every upgrade.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  restore-keycloak, backup-postgresql, export-keycloak-realm,
  upgrade-keycloak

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
  docs/19-Keycloak-Installation.md
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
TK_HELP_EOF

tk_begin
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg output-dir value './backups/keycloak' 'path' 0 'Folder for the backup files'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_note 'Backing up Keycloak: database dump, then realm export.'
  tk_call backup-postgresql --database keycloak --output-dir "${OPT_OUTPUT_DIR}"
  tk_call export-keycloak-realm --namespace "$(tk_value 'NS')" --realm "${OPT_REALM}" --output-dir "${OPT_OUTPUT_DIR}/realm-$(tk_value 'STAMP')"
  tk_note "Backup written to ${OPT_OUTPUT_DIR}. The database dump CONTAINS password hashes and client secrets: store it encrypted and restrict access."
}

tk_run main
