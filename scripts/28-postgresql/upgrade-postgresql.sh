#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# upgrade-postgresql.sh - Upgrade the PostgreSQL release to the pinned chart version, keeping the settings in use.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : CHANGE (modifies resources)
# Help      : ./upgrade-postgresql.sh --help
#
# Generated from registry/28-postgresql.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='upgrade-postgresql'
TK_PURPOSE='Upgrade the PostgreSQL release to the pinned chart version, keeping the settings in use.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  upgrade-postgresql  (version 1.0.0, category 28-postgresql)

PURPOSE
  Upgrade the PostgreSQL release to the pinned chart version, keeping the
  settings in use.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script moves the PostgreSQL databases to the
  pinned version with Helm.

WHEN TO USE
  - A newer pinned version or new settings must be rolled out.

USAGE
  Linux/macOS   ./upgrade-postgresql.sh [OPTIONS]
  Windows       upgrade-postgresql.bat [OPTIONS]
  PowerShell    .\upgrade-postgresql.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./upgrade-postgresql.sh --dry-run
    ./upgrade-postgresql.sh --timeout 10m
  Windows
    upgrade-postgresql.bat --dry-run
    upgrade-postgresql.bat --timeout 10m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<ns>
  helm upgrade --install <pinned postgresql chart from config/versions.yaml> --wait [--values=<pv>]
  --reuse-values

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: The database pod restarts: Keycloak loses its database
  for up to a minute and recovers by itself..
  Administrator permissions: not required.
  Take a backup first: backup-postgresql.
  The data lives on a PersistentVolume. Removing the Helm release keeps the
  PersistentVolumeClaim; the data is only deleted when you delete the claim
  on purpose.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  backup-postgresql, get-postgresql-status, check-postgresql-readiness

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
tk_arg namespace value '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg values multi '' 'file' 0 'Helm values file (repeatable)'
tk_arg chart-version value '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a
  if ! tk_ok h status "$(tk_value 'VER.postgresql.release')" "--namespace=$(tk_value 'NS')"; then
    tk_fail 6 "PostgreSQL is not installed in namespace $(tk_value 'NS'). Use install-postgresql."
  fi
  tk_warn 'A new MAJOR PostgreSQL version cannot read the old data folder. Minor upgrades (18.6 to 18.7) are safe; for a major upgrade use backup-postgresql, a fresh installation and restore-postgresql.'
  OPT_PV="$(tk_value 'ROOT')/helm/postgresql/values-$(tk_value 'CFG.PLATFORM').yaml"
  if ! tk_ok fn tk_path_exists "${OPT_PV}"; then
    OPT_PV=''
  fi
  a=(postgresql)
  [ -n "${OPT_PV}" ] && a+=("--values=${OPT_PV}")
  a+=(--reuse-values)
  tk_helm_component "${a[@]}"
}

tk_run main
