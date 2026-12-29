#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-cluster-roles.sh - List ClusterRoles (without the built-in 'system:' roles by default), or show the rules of one.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : read-only
# Help      : ./get-cluster-roles.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-cluster-roles'
TK_PURPOSE='List ClusterRoles (without the built-in '\''system:'\'' roles by default), or show the rules of one.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-cluster-roles  (version 1.0.0, category 15-rbac)

PURPOSE
  List ClusterRoles (without the built-in 'system:' roles by default), or
  show the rules of one.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script reads the current
  permission rules and shows them, so you can see what exists and how it is
  doing.

WHEN TO USE
  - You want to see the current permission rules.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-roles.sh [OPTIONS]
  Windows       get-cluster-roles.bat [OPTIONS]
  PowerShell    .\get-cluster-roles.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Show the rules of this ClusterRole
  --include-system      Also list the built-in roles whose names start with
                        system:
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
    ./get-cluster-roles.sh
    ./get-cluster-roles.sh --name view
    ./get-cluster-roles.sh --include-system --output csv
  Windows
    get-cluster-roles.bat
    get-cluster-roles.bat --name view
    get-cluster-roles.bat --include-system --output csv

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get clusterrole <name> -o go-template=<fields>
  kubectl get clusterroles -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The built-in roles view, edit, admin and cluster-admin exist in every
  cluster.
  cluster-admin allows everything. Bind it to as few subjects as possible.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list clusterrole
  get, list clusterroles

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
  get-cluster-role-bindings, create-cluster-role, get-roles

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
tk_arg name value '' 'str' 0 'Show the rules of this ClusterRole'
tk_arg include-system flag '' '' 0 'Also list the built-in roles whose names start with system:'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_rule_rows <<'TK_BLOCK_EOF' || true
{{range .rules}}{{range .apiGroups}}{{if eq . ""}}core{{else}}{{.}}{{end}} {{end}}{{"\t"}}{{range .resources}}{{.}} {{end}}{{range .nonResourceURLs}}{{.}} {{end}}{{"\t"}}{{range .verbs}}{{.}} {{end}}{{"\t"}}{{range .resourceNames}}{{.}} {{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rule_rows="${TPL_rule_rows%$'\n'}"

main() {
  if [ -n "${OPT_NAME}" ]; then
    tk_table 'API-GROUPS,RESOURCES,VERBS,RESOURCE-NAMES' ctpl "${TPL_rule_rows}" clusterrole "${OPT_NAME}"
  elif [ -n "${OPT_INCLUDE_SYSTEM}" ]; then
    tk_table 'NAME,RULES,WILDCARDS,AGGREGATED,AGE:age' ctpl '{{range .items}}{{.metadata.name}}{{"\t"}}{{len (or .rules (slice "" 0 0))}}{{"\t"}}{{$w := ""}}{{range .rules}}{{range .verbs}}{{if eq . "*"}}{{$w = "yes"}}{{end}}{{end}}{{range .resources}}{{if eq . "*"}}{{$w = "yes"}}{{end}}{{end}}{{end}}{{$w}}{{"\t"}}{{with .aggregationRule}}yes{{end}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}' clusterroles
  else
    tk_table 'NAME,RULES,WILDCARDS,AGGREGATED,AGE:age' ctpl '{{range .items}}{{if ne (printf "%.7s" .metadata.name) "system:"}}{{.metadata.name}}{{"\t"}}{{len (or .rules (slice "" 0 0))}}{{"\t"}}{{$w := ""}}{{range .rules}}{{range .verbs}}{{if eq . "*"}}{{$w = "yes"}}{{end}}{{end}}{{range .resources}}{{if eq . "*"}}{{$w = "yes"}}{{end}}{{end}}{{end}}{{$w}}{{"\t"}}{{with .aggregationRule}}yes{{end}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}{{end}}' clusterroles
  fi
}

tk_run main
