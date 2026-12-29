#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# backup-postgresql.sh - Back up one database into a local file with pg_dump.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : read-only
# Help      : ./backup-postgresql.sh --help
#
# Generated from registry/28-postgresql.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='backup-postgresql'
TK_PURPOSE='Back up one database into a local file with pg_dump.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  backup-postgresql  (version 1.0.0, category 28-postgresql)

PURPOSE
  Back up one database into a local file with pg_dump.

SIMPLE EXPLANATION
  A backup is a photocopy of the whole filing cabinet, taken while the
  office keeps working. It is only worth something if you have tried, at
  least once, to rebuild a cabinet from it (restore-postgresql into a test
  database).

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-postgresql.sh [OPTIONS]
  Windows       backup-postgresql.bat [OPTIONS]
  PowerShell    .\backup-postgresql.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --database VALUE      Database name [default: profile POSTGRES_DATABASE]
  --output-dir VALUE    Folder for the backup file [default:
                        ./backups/postgresql]
  --force               Overwrite an existing file
  --dry-run             Preview the change without applying it
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./backup-postgresql.sh --dry-run
    ./backup-postgresql.sh
    ./backup-postgresql.sh --database keycloak --output-dir ./backups/before-upgrade
  Windows
    backup-postgresql.bat --dry-run
    backup-postgresql.bat
    backup-postgresql.bat --database keycloak --output-dir .\backups/before-upgrade

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs psql inside the database pod (kubectl exec) through the local socket.
  Needs the pods/exec permission in the database namespace.
  The file is a pg_dump archive in custom format, named
  DATABASE-TIMESTAMP.dump, created with owner-only permissions. It is a
  consistent snapshot; the database stays in use while it runs.
  The dump contains EVERYTHING in the database - for Keycloak that includes
  password hashes, client secrets and personal data. Store it encrypted,
  restrict access, and delete old copies.
  The archive travels as text through kubectl and through memory: fine for
  demonstration databases of some megabytes. For large databases use a
  scheduled backup inside the cluster or a managed database service.
  The cluster is not changed: the script only reads the database and writes
  one local file. With --dry-run nothing is read or written.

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
  restore-postgresql, backup-keycloak, get-postgresql-storage,
  list-postgresql-databases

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
tk_arg output-dir value './backups/postgresql' 'path' 0 'Folder for the backup file'
tk_arg force flag '' '' 0 'Overwrite an existing file'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg namespace value '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_pg_dump "$(tk_value 'NS')" "${OPT_DATABASE}" "${OPT_OUTPUT_DIR}/${OPT_DATABASE}-$(tk_value 'STAMP').dump"
}

tk_run main
