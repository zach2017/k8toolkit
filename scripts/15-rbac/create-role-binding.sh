#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-role-binding.sh - Give a Role (or a ClusterRole, limited to one namespace) to users, groups or service accounts.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : CHANGE (modifies resources)
# Help      : ./create-role-binding.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-role-binding'
TK_PURPOSE='Give a Role (or a ClusterRole, limited to one namespace) to users, groups or service accounts.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-role-binding  (version 1.0.0, category 15-rbac)

PURPOSE
  Give a Role (or a ClusterRole, limited to one namespace) to users, groups
  or service accounts.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script creates new
  permission rules from the options you give it.

WHEN TO USE
  - You need a new permission rule.

USAGE
  Linux/macOS   ./create-role-binding.sh --name VALUE [OPTIONS]
  Windows       create-role-binding.bat --name VALUE [OPTIONS]
  PowerShell    .\create-role-binding.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          RoleBinding name

OPTIONAL ARGUMENTS
  --role VALUE          Role of this namespace to grant
  --cluster-role VALUE  ClusterRole to grant inside this namespace (for
                        example view or edit)
  --user VALUE          User name as the cluster knows it (repeatable)
  --group VALUE         Group name (repeatable); for AKS with Entra ID this
                        is the group object ID
  --service-account VALUE
                        Service account as NAMESPACE:NAME (repeatable)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./create-role-binding.sh --namespace demo --name jane-read-only --role tk-read-only-developer --user jane@example.com
    ./create-role-binding.sh --namespace demo --name ci-deployer --role tk-deployment-automation --service-account demo:ci-deployer --dry-run
    ./create-role-binding.sh --namespace demo --name developers-view --cluster-role view --group developers
  Windows
    create-role-binding.bat --namespace demo --name jane-read-only --role tk-read-only-developer --user jane@example.com
    create-role-binding.bat --namespace demo --name ci-deployer --role tk-deployment-automation --service-account demo:ci-deployer --dry-run
    create-role-binding.bat --namespace demo --name developers-view --cluster-role view --group developers

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create rolebinding <name> [--role=<role>] [--clusterrole=<cluster-role>] [--user=<_>]
  [--group=<_>] [--serviceaccount=<_>] --dry-run=client -o yaml | kubectl apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The role of an existing binding cannot be changed; delete the binding and
  create it again.
  User and group names are whatever your cluster's sign-in system sends. On
  AKS with Microsoft Entra ID, users are object IDs or UPNs and groups are
  object IDs.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch rolebinding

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
  create-role, get-role-bindings, check-user-permission,
  check-service-account-permission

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
tk_arg name value '' 'k8sname' 1 'RoleBinding name'
tk_arg role value '' 'k8sname' 0 'Role of this namespace to grant'
tk_arg cluster-role value '' 'str' 0 'ClusterRole to grant inside this namespace (for example view or edit)'
tk_arg user multi '' 'str' 0 'User name as the cluster knows it (repeatable)'
tk_arg group multi '' 'str' 0 'Group name (repeatable); for AKS with Entra ID this is the group object ID'
tk_arg service-account multi '' 'str' 0 'Service account as NAMESPACE:NAME (repeatable)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a _i _k _v
  tk_oneof role cluster-role
  if [ -z "${OPT_USER}" ] && [ -z "${OPT_GROUP}" ] && [ -z "${OPT_SERVICE_ACCOUNT}" ]; then
    tk_fail 2 'Give at least one subject: --user, --group or --service-account NAMESPACE:NAME.'
  fi
  if [ "${OPT_CLUSTER_ROLE}" = cluster-admin ]; then
    tk_warn 'Granting cluster-admin inside a namespace gives full control of that namespace, including its Secrets and RBAC.'
  fi
  a=("Create or update rolebinding/${OPT_NAME}" rolebinding "${OPT_NAME}")
  [ -n "${OPT_ROLE}" ] && a+=("--role=${OPT_ROLE}")
  [ -n "${OPT_CLUSTER_ROLE}" ] && a+=("--clusterrole=${OPT_CLUSTER_ROLE}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--user=${_i}"); done < <(tk_items "${OPT_USER}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--group=${_i}"); done < <(tk_items "${OPT_GROUP}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--serviceaccount=${_i}"); done < <(tk_items "${OPT_SERVICE_ACCOUNT}")
  tk_ensure "${a[@]}"
}

tk_run main
