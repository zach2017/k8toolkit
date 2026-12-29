#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-cluster-role-binding.sh - Give a ClusterRole to users, groups or service accounts for the WHOLE cluster.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : ./create-cluster-role-binding.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-cluster-role-binding'
TK_PURPOSE='Give a ClusterRole to users, groups or service accounts for the WHOLE cluster.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-cluster-role-binding  (version 1.0.0, category 15-rbac)

PURPOSE
  Give a ClusterRole to users, groups or service accounts for the WHOLE
  cluster.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script creates new
  permission rules from the options you give it.

WHEN TO USE
  - You need a new permission rule.

USAGE
  Linux/macOS   ./create-cluster-role-binding.sh --name VALUE --cluster-role VALUE [OPTIONS]
  Windows       create-cluster-role-binding.bat --name VALUE --cluster-role VALUE [OPTIONS]
  PowerShell    .\create-cluster-role-binding.ps1 --name VALUE --cluster-role VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          ClusterRoleBinding name
  --cluster-role VALUE  ClusterRole to grant

OPTIONAL ARGUMENTS
  --user VALUE          User name as the cluster knows it (repeatable)
  --group VALUE         Group name (repeatable)
  --service-account VALUE
                        Service account as NAMESPACE:NAME (repeatable)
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
    ./create-cluster-role-binding.sh --name monitoring-reader --cluster-role tk-monitoring-reader --service-account monitoring:prometheus
    ./create-cluster-role-binding.sh --name platform-admins --cluster-role cluster-admin --group platform-admins --dry-run
  Windows
    create-cluster-role-binding.bat --name monitoring-reader --cluster-role tk-monitoring-reader --service-account monitoring:prometheus
    create-cluster-role-binding.bat --name platform-admins --cluster-role cluster-admin --group platform-admins --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create clusterrolebinding <name> --clusterrole=<cluster-role> [--user=<_>] [--group=<_>]
  [--serviceaccount=<_>] --dry-run=client -o yaml | kubectl apply -f -

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  A cluster-wide binding applies to every namespace, including ones created
  later. Use create-role-binding when one namespace is enough.
  Granting cluster-admin always asks for confirmation (or --yes).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch clusterrolebinding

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
  get-cluster-role-bindings, create-cluster-role, create-role-binding,
  generate-security-report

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
  docs/32-Security-Best-Practices.md
  https://kubernetes.io/docs/reference/access-authn-authz/rbac/
  https://kubernetes.io/docs/reference/access-authn-authz/authorization/
  https://kubernetes.io/docs/concepts/security/rbac-good-practices/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'str' 1 'ClusterRoleBinding name'
tk_arg cluster-role value '' 'str' 1 'ClusterRole to grant'
tk_arg user multi '' 'str' 0 'User name as the cluster knows it (repeatable)'
tk_arg group multi '' 'str' 0 'Group name (repeatable)'
tk_arg service-account multi '' 'str' 0 'Service account as NAMESPACE:NAME (repeatable)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a _i _k _v
  if [ -z "${OPT_USER}" ] && [ -z "${OPT_GROUP}" ] && [ -z "${OPT_SERVICE_ACCOUNT}" ]; then
    tk_fail 2 'Give at least one subject: --user, --group or --service-account NAMESPACE:NAME.'
  fi
  if [ "${OPT_CLUSTER_ROLE}" = cluster-admin ]; then
    tk_warn 'cluster-admin allows EVERYTHING in the cluster: reading every Secret, deleting every namespace, changing RBAC.'
    tk_confirm "Grant cluster-admin for the whole cluster with binding '${OPT_NAME}'?"
  fi
  a=("Create or update clusterrolebinding/${OPT_NAME}" clusterrolebinding "${OPT_NAME}" "--clusterrole=${OPT_CLUSTER_ROLE}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--user=${_i}"); done < <(tk_items "${OPT_USER}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--group=${_i}"); done < <(tk_items "${OPT_GROUP}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--serviceaccount=${_i}"); done < <(tk_items "${OPT_SERVICE_ACCOUNT}")
  tk_censure "${a[@]}"
}

tk_run main
