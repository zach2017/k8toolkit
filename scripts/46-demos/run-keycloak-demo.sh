#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# run-keycloak-demo.sh - Install PostgreSQL and Keycloak and configure the demonstration realm with its roles, groups, clients and users (or reuse what is there).
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : ./run-keycloak-demo.sh --help
#
# Generated from registry/46-demos.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='run-keycloak-demo'
TK_PURPOSE='Install PostgreSQL and Keycloak and configure the demonstration realm with its roles, groups, clients and users (or reuse what is there).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  run-keycloak-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Install PostgreSQL and Keycloak and configure the demonstration realm with
  its roles, groups, clients and users (or reuse what is there).

SIMPLE EXPLANATION
  Keycloak is the front office of the school: it keeps the list of students,
  their classes (groups) and what each may do (roles), and it issues the
  hall passes. PostgreSQL is its filing cabinet.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-keycloak-demo.sh [OPTIONS]
  Windows       run-keycloak-demo.bat [OPTIONS]
  PowerShell    .\run-keycloak-demo.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --start-at VALUE      Begin at this step id
  --stop-after VALUE    Stop after this step id
  --skip VALUE          Comma-separated step ids to skip
  --resume              Skip steps that already completed
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./run-keycloak-demo.sh --namespace demo --profile kind --dry-run
    ./run-keycloak-demo.sh --namespace demo --profile kind
    ./run-keycloak-demo.sh --namespace demo --resume
  Windows
    run-keycloak-demo.bat --namespace demo --profile kind --dry-run
    run-keycloak-demo.bat --namespace demo --profile kind
    run-keycloak-demo.bat --namespace demo --resume

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  step context: check-cluster-connectivity
  step ns-database: create-namespace --namespace <postgres_namespace>
  step ns-identity: create-namespace --namespace <keycloak_namespace>
  step ns-apps: create-namespace --namespace <ns>
  step db-secret: create-postgresql-secret
  kubectl get statefulset postgresql --namespace=<postgres_namespace> -o name
  step postgresql: install-postgresql
  step admin-secret: create-keycloak-admin-secret
  kubectl get statefulset keycloak --namespace=<keycloak_namespace> -o name
  step keycloak: install-keycloak
  step sso: configure-sso --namespace <ns>
  step validate: validate-keycloak-realm

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  Components that are already installed are reused and not recorded as part
  of the demonstration; cleanup-demo will not remove them.
  --dry-run passes through every step: nothing is changed.
  Passwords, client secrets and private keys are generated in the cluster or
  on this computer and never printed. See export-demo-user-credentials for
  the passwords of the demonstration users.
  Existing passwords, client secrets and realm objects are kept; nothing is
  reset on a second run.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list statefulset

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
  run-complete-demo, run-sso-demo, install-keycloak, install-keycloak-realm,
  configure-sso, export-demo-user-credentials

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
  docs/45-Hands-On-Labs.md
  https://kubernetes.io/docs/concepts/overview/
  https://istio.io/latest/docs/setup/getting-started/
  https://www.keycloak.org/getting-started/getting-started-kube
============================================================
TK_HELP_EOF

tk_begin
tk_arg start-at value '' 'name' 0 'Begin at this step id'
tk_arg stop-after value '' 'name' 0 'Stop after this step id'
tk_arg skip value '' 'str' 0 'Comma-separated step ids to skip'
tk_arg resume flag '' '' 0 'Skip steps that already completed'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_steps_begin keycloak
  tk_step context 'Check the connection to the cluster' check-cluster-connectivity
  tk_step ns-database "Create the namespace $(tk_value 'CFG.POSTGRES_NAMESPACE')" create-namespace --namespace "$(tk_value 'CFG.POSTGRES_NAMESPACE')"
  tk_step ns-identity "Create the namespace $(tk_value 'CFG.KEYCLOAK_NAMESPACE')" create-namespace --namespace "$(tk_value 'CFG.KEYCLOAK_NAMESPACE')"
  tk_step ns-apps "Create the namespace $(tk_value 'NS')" create-namespace --namespace "$(tk_value 'NS')"
  tk_step db-secret 'Generate the database passwords' create-postgresql-secret
  if tk_ok k get statefulset postgresql "--namespace=$(tk_value 'CFG.POSTGRES_NAMESPACE')" -o name; then
    tk_note "PostgreSQL is already installed in namespace $(tk_value 'CFG.POSTGRES_NAMESPACE'): it is reused."
  else
    tk_step postgresql 'Install PostgreSQL' install-postgresql
  fi
  tk_step admin-secret 'Generate the Keycloak administrator password' create-keycloak-admin-secret
  if tk_ok k get statefulset keycloak "--namespace=$(tk_value 'CFG.KEYCLOAK_NAMESPACE')" -o name; then
    tk_note "Keycloak is already installed in namespace $(tk_value 'CFG.KEYCLOAK_NAMESPACE'): it is reused."
  else
    tk_step keycloak 'Install Keycloak' install-keycloak
  fi
  tk_step sso 'Client secrets, user passwords and the realm' configure-sso --namespace "$(tk_value 'NS')"
  tk_step validate 'Check the realm (roles, groups, clients, users)' validate-keycloak-realm
  tk_steps_end
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Realm $(tk_value 'CFG.KEYCLOAK_REALM') is ready: roles admin, developer, user, viewer, service-reader, service-writer; users admin, developer, user1, viewer."
    tk_note 'Passwords of the demonstration users: export-demo-user-credentials (writes a private file). Administration console: port-forward-keycloak.'
  fi
}

tk_run main
