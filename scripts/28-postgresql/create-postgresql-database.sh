#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-postgresql-database.sh - Create a database owned by an existing user.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : CHANGE (modifies resources)
# Help      : ./create-postgresql-database.sh --help
#
# Generated from registry/28-postgresql.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-postgresql-database'
TK_PURPOSE='Create a database owned by an existing user.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-postgresql-database  (version 1.0.0, category 28-postgresql)

PURPOSE
  Create a database owned by an existing user.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script creates new PostgreSQL databases from
  the options you give it.

WHEN TO USE
  - You need a new PostgreSQL database.

USAGE
  Linux/macOS   ./create-postgresql-database.sh --database VALUE --owner VALUE [OPTIONS]
  Windows       create-postgresql-database.bat --database VALUE --owner VALUE [OPTIONS]
  PowerShell    .\create-postgresql-database.ps1 --database VALUE --owner VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --database VALUE      Name of the new database
  --owner VALUE         Existing database user who will own it

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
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
    ./create-postgresql-database.sh --database shop --owner shop --dry-run
    ./create-postgresql-database.sh --database shop --owner shop
  Windows
    create-postgresql-database.bat --database shop --owner shop --dry-run
    create-postgresql-database.bat --database shop --owner shop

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
  Runs psql inside the database pod (kubectl exec) through the local socket.
  Needs the pods/exec permission in the database namespace.
  psql has no dry run: --dry-run prints the statement that WOULD run and
  changes nothing.
  Names are passed to psql as variables and quoted by psql itself, so
  unusual characters cannot break out of the statement.
  Create the owner first: create-postgresql-user.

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
  create-postgresql-user, grant-postgresql-permissions,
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
tk_arg database value '' 'name' 1 'Name of the new database'
tk_arg owner value '' 'name' 1 'Existing database user who will own it'
tk_arg namespace value '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  OPT_HAVE="$(tk_get_try fn tk_pg "$(tk_value 'NS')" postgres 'SELECT 1 FROM pg_database WHERE datname = :'\''db'\''' "db=${OPT_DATABASE}")"
  if [ -n "${OPT_HAVE}" ]; then
    tk_note "Database ${OPT_DATABASE} already exists. Nothing was changed."
  else
    tk_pg_run "$(tk_value 'NS')" postgres 'CREATE DATABASE :"db" OWNER :"owner"' "db=${OPT_DATABASE}" "owner=${OPT_OWNER}"
    if [ -z "${OPT_DRY_RUN}" ]; then
      tk_note "Database ${OPT_DATABASE} was created, owned by ${OPT_OWNER}."
    fi
  fi
}

tk_run main
