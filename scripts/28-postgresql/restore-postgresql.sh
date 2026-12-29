#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# restore-postgresql.sh - Restore one database from a backup file made by backup-postgresql (existing content is replaced).
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : ./restore-postgresql.sh --help
#
# Generated from registry/28-postgresql.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='restore-postgresql'
TK_PURPOSE='Restore one database from a backup file made by backup-postgresql (existing content is replaced).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  restore-postgresql  (version 1.0.0, category 28-postgresql)

PURPOSE
  Restore one database from a backup file made by backup-postgresql
  (existing content is replaced).

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script puts saved PostgreSQL databases back
  into the cluster. Existing ones can be overwritten, so it asks first.

WHEN TO USE
  - Something was lost or broken and you have a backup.

USAGE
  Linux/macOS   ./restore-postgresql.sh --backup-file VALUE [OPTIONS]
  Windows       restore-postgresql.bat --backup-file VALUE [OPTIONS]
  PowerShell    .\restore-postgresql.ps1 --backup-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --backup-file VALUE   Backup file to restore (.dump)

OPTIONAL ARGUMENTS
  --database VALUE      Database name [default: profile POSTGRES_DATABASE]
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./restore-postgresql.sh --backup-file ./backups/postgresql/keycloak-20261228T101500Z.dump --dry-run
    ./restore-postgresql.sh --backup-file ./backups/postgresql/keycloak-20261228T101500Z.dump --yes
  Windows
    restore-postgresql.bat --backup-file .\backups/postgresql/keycloak-20261228T101500Z.dump --dry-run
    restore-postgresql.bat --backup-file .\backups/postgresql/keycloak-20261228T101500Z.dump --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: Applications that use the database see errors or stale
  data during the restore. Stop Keycloak first (scale-keycloak --replicas 0)
  and start it afterwards..
  Administrator permissions: not required.
  Runs psql inside the database pod (kubectl exec) through the local socket.
  Needs the pods/exec permission in the database namespace.
  The restore runs in ONE transaction: the database ends up fully restored,
  or (on any error) exactly as it was.
  You are asked to type the database name (or pass --yes in automation).
  Restore into the same PostgreSQL major version, and for Keycloak into the
  same Keycloak version, that the backup came from.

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
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  backup-postgresql, restore-keycloak, scale-keycloak,
  check-postgresql-readiness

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
  https://www.postgresql.org/docs/18/index.html
  https://hub.docker.com/_/postgres
  https://www.keycloak.org/server/db
============================================================
TK_HELP_EOF

tk_begin
tk_arg database value '@CFG:POSTGRES_DATABASE' 'name' 0 'Database name'
tk_arg backup-file value '' 'file' 1 'Backup file to restore (.dump)'
tk_arg namespace value '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_confirm_name "${OPT_DATABASE}" "Restoring REPLACES everything in database ${OPT_DATABASE} with the content of ${OPT_BACKUP_FILE}."
  OPT_YES=true
  tk_pg_restore "$(tk_value 'NS')" "${OPT_DATABASE}" "${OPT_BACKUP_FILE}"
}

tk_run main
