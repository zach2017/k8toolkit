#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-roles.sh - List Roles of a namespace, or show the rules of one Role.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : read-only
# Help      : ./get-roles.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-roles'
TK_PURPOSE='List Roles of a namespace, or show the rules of one Role.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-roles  (version 1.0.0, category 15-rbac)

PURPOSE
  List Roles of a namespace, or show the rules of one Role.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script reads the current
  permission rules and shows them, so you can see what exists and how it is
  doing.

WHEN TO USE
  - You want to see the current permission rules.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-roles.sh [OPTIONS]
  Windows       get-roles.bat [OPTIONS]
  PowerShell    .\get-roles.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Show the rules of this Role
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, json, csv, yaml, markdown,
                        html, text (default: profile value, else table)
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
    ./get-roles.sh --namespace demo
    ./get-roles.sh --namespace demo --name tk-read-only-developer
    ./get-roles.sh --all-namespaces --output json
  Windows
    get-roles.bat --namespace demo
    get-roles.bat --namespace demo --name tk-read-only-developer
    get-roles.bat --all-namespaces --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get role <name> -o go-template=<fields>
  kubectl get roles -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  WILDCARDS yes means a rule uses * for verbs or resources - more than least
  privilege usually needs.
  A Role grants nothing until a RoleBinding points at it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list role
  get, list roles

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
  get-role-bindings, create-role, get-cluster-roles,
  get-effective-permissions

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
tk_arg name value '' 'k8sname' 0 'Show the rules of this Role'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg all-namespaces flag '' '' 0 'Search every namespace'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_rule_rows <<'TK_BLOCK_EOF' || true
{{range .rules}}{{range .apiGroups}}{{if eq . ""}}core{{else}}{{.}}{{end}} {{end}}{{"\t"}}{{range .resources}}{{.}} {{end}}{{range .nonResourceURLs}}{{.}} {{end}}{{"\t"}}{{range .verbs}}{{.}} {{end}}{{"\t"}}{{range .resourceNames}}{{.}} {{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rule_rows="${TPL_rule_rows%$'\n'}"

IFS= read -r -d '' TPL_role_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{len (or .rules (slice "" 0 0))}}{{"\t"}}{{$w := ""}}{{range .rules}}{{range .verbs}}{{if eq . "*"}}{{$w = "yes"}}{{end}}{{end}}{{range .resources}}{{if eq . "*"}}{{$w = "yes"}}{{end}}{{end}}{{end}}{{$w}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_role_rows="${TPL_role_rows%$'\n'}"

main() {
  if [ -n "${OPT_NAME}" ]; then
    tk_table 'API-GROUPS,RESOURCES,VERBS,RESOURCE-NAMES' tpl "${TPL_rule_rows}" role "${OPT_NAME}"
  else
    tk_table 'NAMESPACE,NAME,RULES,WILDCARDS,AGE:age' tpl "${TPL_role_rows}" roles
  fi
}

tk_run main
