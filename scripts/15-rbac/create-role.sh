#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-role.sh - Create or update a Role that allows chosen verbs on chosen resources in one namespace.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : CHANGE (modifies resources)
# Help      : ./create-role.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-role'
TK_PURPOSE='Create or update a Role that allows chosen verbs on chosen resources in one namespace.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-role  (version 1.0.0, category 15-rbac)

PURPOSE
  Create or update a Role that allows chosen verbs on chosen resources in
  one namespace.

SIMPLE EXPLANATION
  A Role is a job description: 'may look at pods and read their logs'. It
  names actions (verbs) and things (resources). Nobody has the job until a
  RoleBinding hires someone into it.

WHEN TO USE
  - You need a new permission rule.

USAGE
  Linux/macOS   ./create-role.sh --name VALUE --verb VALUE --resource VALUE [OPTIONS]
  Windows       create-role.bat --name VALUE --verb VALUE --resource VALUE [OPTIONS]
  PowerShell    .\create-role.ps1 --name VALUE --verb VALUE --resource VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Role name
  --verb VALUE          Allowed action (repeatable): get, list, watch,
                        create, update, patch, delete ...
  --resource VALUE      Resource the verbs apply to (repeatable), for
                        example pods, deployments.apps, pods/log

OPTIONAL ARGUMENTS
  --resource-name VALUE Limit the rule to objects with this name
                        (repeatable)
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
    ./create-role.sh --namespace demo --name pod-reader --verb get --verb list --verb watch --resource pods --resource pods/log
    ./create-role.sh --namespace demo --name config-editor --verb get --verb update --resource configmaps --resource-name demo-config --dry-run
  Windows
    create-role.bat --namespace demo --name pod-reader --verb get --verb list --verb watch --resource pods --resource pods/log
    create-role.bat --namespace demo --name config-editor --verb get --verb update --resource configmaps --resource-name demo-config --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create role <name> [--verb=<_>] [--resource=<_>] [--resource-name=<_>] --dry-run=client -o
  yaml | kubectl apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Wildcards (*) are not accepted here on purpose. Least privilege means
  listing what is needed.
  Name a resource of an API group as resource.group, for example
  deployments.apps or virtualservices.networking.istio.io.
  Ready-made least-privilege roles are in manifests/rbac
  (apply-rbac-persona).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch role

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
  create-role-binding, get-roles, apply-rbac-persona, check-user-permission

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
tk_arg name value '' 'k8sname' 1 'Role name'
tk_arg verb multi '' 'enum:get,list,watch,create,update,patch,delete,deletecollection,impersonate,bind,escalate,use,approve,sign' 1 'Allowed action (repeatable): get, list, watch, create, update, patch, delete ...'
tk_arg resource multi '' 'str' 1 'Resource the verbs apply to (repeatable), for example pods, deployments.apps, pods/log'
tk_arg resource-name multi '' 'str' 0 'Limit the rule to objects with this name (repeatable)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a _i _k _v
  a=("Create or update role/${OPT_NAME}" role "${OPT_NAME}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--verb=${_i}"); done < <(tk_items "${OPT_VERB}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--resource=${_i}"); done < <(tk_items "${OPT_RESOURCE}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--resource-name=${_i}"); done < <(tk_items "${OPT_RESOURCE_NAME}")
  tk_ensure "${a[@]}"
  tk_note 'The Role grants nothing by itself. Bind it with create-role-binding.'
}

tk_run main
