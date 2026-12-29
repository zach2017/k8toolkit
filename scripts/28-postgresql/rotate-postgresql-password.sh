#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# rotate-postgresql-password.sh - Give the application database user a new random password - in both Kubernetes Secrets and in PostgreSQL itself.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : CHANGE (modifies resources)
# Help      : ./rotate-postgresql-password.sh --help
#
# Generated from registry/28-postgresql.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='rotate-postgresql-password'
TK_PURPOSE='Give the application database user a new random password - in both Kubernetes Secrets and in PostgreSQL itself.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  rotate-postgresql-password  (version 1.0.0, category 28-postgresql)

PURPOSE
  Give the application database user a new random password - in both
  Kubernetes Secrets and in PostgreSQL itself.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script replaces a credential or certificate
  with a fresh one.

WHEN TO USE
  - On a schedule, or after a suspected leak.

USAGE
  Linux/macOS   ./rotate-postgresql-password.sh [OPTIONS]
  Windows       rotate-postgresql-password.bat [OPTIONS]
  PowerShell    .\rotate-postgresql-password.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --username VALUE      Application database user [default: keycloak]
  --keycloak-namespace VALUE
                        Namespace of Keycloak's copy (Secret keycloak-db)
                        [default: profile KEYCLOAK_NAMESPACE]
  --generate VALUE      Length of the new password [default: 32]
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
    ./rotate-postgresql-password.sh --dry-run
    ./rotate-postgresql-password.sh --yes
  Windows
    rotate-postgresql-password.bat --dry-run
    rotate-postgresql-password.bat --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret postgresql-auth -o name
  kubectl patch secret postgresql-auth --type=merge --patch-file=<tmp>/app.json (adds
  --dry-run=server with --dry-run)
  kubectl patch secret keycloak-db --namespace=<keycloak-namespace> --type=merge
  --patch-file=<tmp>/app.json (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: Keycloak's open database connections keep working, but
  new ones fail until Keycloak has been restarted with the new password..
  Administrator permissions: not required.
  Runs psql inside the database pod (kubectl exec) through the local socket.
  Needs the pods/exec permission in the database namespace.
  The new password goes to PostgreSQL on standard input (ALTER ROLE), never
  on a command line.
  If a step fails halfway, run the script again: the Kubernetes Secret is
  the source of truth and the database is set from it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret
  patch secret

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-postgresql-secret, restart-keycloak, check-keycloak-database,
  check-postgresql-connectivity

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
tk_arg username value 'keycloak' 'name' 0 'Application database user'
tk_arg keycloak-namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of Keycloak'\''s copy (Secret keycloak-db)'
tk_arg generate value '32' 'posint' 0 'Length of the new password'
tk_arg namespace value '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  OPT_KEEP_NEWLINE=''
  if ! tk_ok kn get secret postgresql-auth -o name; then
    tk_fail 6 "Secret postgresql-auth was not found in namespace $(tk_value 'NS'). Run create-postgresql-secret."
  fi
  tk_confirm "Changing the password of database user ${OPT_USERNAME}: Keycloak must be restarted afterwards and cannot reach the database until then."
  if [ -n "${OPT_DRY_RUN}" ]; then
    tk_note "PREVIEW: would generate a new password, store it in secret/postgresql-auth ($(tk_value 'NS')) and secret/keycloak-db (${OPT_KEYCLOAK_NAMESPACE}), and run ALTER ROLE ${OPT_USERNAME} in PostgreSQL."
  else
    tk_write_to "$(tk_value 'TMP')/app-password.txt" fn tk_random_string "${OPT_GENERATE}"
    OPT_VALUE_FILE="$(tk_value 'TMP')/app-password.txt"
    OPT_GENERATE=''
    tk_secret_patch_file "$(tk_value 'TMP')/app.json" password
    tk_mutate 'Store the new application password in secret/postgresql-auth (value hidden)' patch secret postgresql-auth --type=merge "--patch-file=$(tk_value 'TMP')/app.json"
    tk_cmutate 'Store the same password in secret/keycloak-db (value hidden)' patch secret keycloak-db "--namespace=${OPT_KEYCLOAK_NAMESPACE}" --type=merge "--patch-file=$(tk_value 'TMP')/app.json"
    tk_pg_password "$(tk_value 'NS')" "${OPT_USERNAME}" '' "$(tk_value 'NS')/postgresql-auth" password
    tk_note 'Rotated. Restart Keycloak so that it reads the new password: restart-keycloak'
  fi
}

tk_run main
