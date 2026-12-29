#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-postgresql-secret.sh - Generate the database passwords and store them as Kubernetes Secrets - for PostgreSQL and (the same application password) for Keycloak.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : CHANGE (modifies resources)
# Help      : ./create-postgresql-secret.sh --help
#
# Generated from registry/28-postgresql.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-postgresql-secret'
TK_PURPOSE='Generate the database passwords and store them as Kubernetes Secrets - for PostgreSQL and (the same application password) for Keycloak.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-postgresql-secret  (version 1.0.0, category 28-postgresql)

PURPOSE
  Generate the database passwords and store them as Kubernetes Secrets - for
  PostgreSQL and (the same application password) for Keycloak.

SIMPLE EXPLANATION
  The database and Keycloak must share one secret: the password of the
  database user. This script rolls it once and puts a copy into each one's
  safe, plus a separate master password for the database administrator.

WHEN TO USE
  - You need a new Secret.

USAGE
  Linux/macOS   ./create-postgresql-secret.sh [OPTIONS]
  Windows       create-postgresql-secret.bat [OPTIONS]
  PowerShell    .\create-postgresql-secret.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --username VALUE      Application database user [default: keycloak]
  --database VALUE      Application database [default: keycloak]
  --keycloak-namespace VALUE
                        Namespace where Keycloak reads its copy (Secret
                        keycloak-db) [default: profile KEYCLOAK_NAMESPACE]
  --generate VALUE      Length of each generated password [default: 32]
  --force               Replace the passwords of existing Secrets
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
    ./create-postgresql-secret.sh --dry-run
    ./create-postgresql-secret.sh
    ./create-postgresql-secret.sh --username keycloak --database keycloak
  Windows
    create-postgresql-secret.bat --dry-run
    create-postgresql-secret.bat
    create-postgresql-secret.bat --username keycloak --database keycloak

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace <keycloak-namespace> -o name
  kubectl get secret postgresql-auth -o name
  kubectl create secret generic postgresql-auth --from-literal=username=<username>
  --from-literal=database=<database> --dry-run=client -o yaml | kubectl apply -f -
  kubectl patch secret postgresql-auth --type=merge --patch-file=<tmp>/superuser.json (adds
  --dry-run=server with --dry-run)
  kubectl patch secret postgresql-auth --type=merge --patch-file=<tmp>/app.json (adds
  --dry-run=server with --dry-run)
  kubectl create secret generic keycloak-db --namespace=<keycloak-namespace>
  --from-literal=username=<username> --dry-run=client -o yaml | kubectl apply -f -
  kubectl patch secret keycloak-db --namespace=<keycloak-namespace> --type=merge
  --patch-file=<tmp>/app.json (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Two different random passwords are generated: one for the PostgreSQL
  superuser 'postgres', one for the application user. Nobody sees either.
  PostgreSQL reads the Secret only when it initialises an EMPTY data folder.
  Changing the Secret later does not change a password in the database: use
  rotate-postgresql-password.
  External database: skip install-postgresql; create only keycloak-db
  yourself with the user name and password your database administrator gives
  you (create-secret-from-file).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
  get, list secret
  get, create, patch secret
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
  install-postgresql, rotate-postgresql-password,
  create-keycloak-admin-secret, install-keycloak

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
tk_arg database value 'keycloak' 'name' 0 'Application database'
tk_arg keycloak-namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace where Keycloak reads its copy (Secret keycloak-db)'
tk_arg generate value '32' 'posint' 0 'Length of each generated password'
tk_arg force flag '' '' 0 'Replace the passwords of existing Secrets'
tk_arg namespace value '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  OPT_VALUE_FILE=''
  OPT_KEEP_NEWLINE=''
  if ! tk_ok k get namespace "${OPT_KEYCLOAK_NAMESPACE}" -o name; then
    tk_fail 6 "Namespace ${OPT_KEYCLOAK_NAMESPACE} does not exist. Create it first (create-namespace --name ${OPT_KEYCLOAK_NAMESPACE}): Keycloak's copy of the password goes there."
  fi
  OPT_EXISTS=''
  if tk_ok kn get secret postgresql-auth -o name; then
    OPT_EXISTS=true
  fi
  if [ -n "${OPT_EXISTS}" ] && [ -z "${OPT_FORCE}" ]; then
    tk_note "Secret postgresql-auth already exists in namespace $(tk_value 'NS'); its passwords are kept."
    tk_note 'If Keycloak'\''s copy (keycloak-db) is missing or differs, run rotate-postgresql-password: it writes one new password to both places and to the database.'
  else
    if [ -n "${OPT_DRY_RUN}" ] && [ -z "${OPT_EXISTS}" ]; then
      tk_note "PREVIEW: would create secret/postgresql-auth in $(tk_value 'NS') (keys postgres-password, username, password, database) and secret/keycloak-db in ${OPT_KEYCLOAK_NAMESPACE} (keys username, password) with generated passwords."
    else
      tk_ensure 'Create or update secret/postgresql-auth (names only; passwords follow)' secret generic postgresql-auth "--from-literal=username=${OPT_USERNAME}" "--from-literal=database=${OPT_DATABASE}"
      tk_secret_patch_file "$(tk_value 'TMP')/superuser.json" postgres-password
      tk_mutate 'Store the superuser password in secret/postgresql-auth (value hidden)' patch secret postgresql-auth --type=merge "--patch-file=$(tk_value 'TMP')/superuser.json"
      tk_write_to "$(tk_value 'TMP')/app-password.txt" fn tk_random_string "${OPT_GENERATE}"
      OPT_VALUE_FILE="$(tk_value 'TMP')/app-password.txt"
      OPT_GENERATE=''
      tk_secret_patch_file "$(tk_value 'TMP')/app.json" password
      tk_mutate 'Store the application password in secret/postgresql-auth (value hidden)' patch secret postgresql-auth --type=merge "--patch-file=$(tk_value 'TMP')/app.json"
      tk_censure "Create or update secret/keycloak-db in namespace ${OPT_KEYCLOAK_NAMESPACE} (user name only; the password follows)" secret generic keycloak-db "--namespace=${OPT_KEYCLOAK_NAMESPACE}" "--from-literal=username=${OPT_USERNAME}"
      tk_cmutate 'Store the SAME application password in secret/keycloak-db (value hidden)' patch secret keycloak-db "--namespace=${OPT_KEYCLOAK_NAMESPACE}" --type=merge "--patch-file=$(tk_value 'TMP')/app.json"
    fi
  fi
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Next: install-postgresql, then create-keycloak-admin-secret and install-keycloak.'
  fi
}

tk_run main
