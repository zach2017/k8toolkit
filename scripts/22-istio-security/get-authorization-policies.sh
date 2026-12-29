#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-authorization-policies.sh - List AuthorizationPolicies with action, workload selector and a summary of their rules.
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : read-only
# Help      : ./get-authorization-policies.sh --help
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-authorization-policies'
TK_PURPOSE='List AuthorizationPolicies with action, workload selector and a summary of their rules.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-authorization-policies  (version 1.0.0, category 22-istio-security)

PURPOSE
  List AuthorizationPolicies with action, workload selector and a summary of
  their rules.

SIMPLE EXPLANATION
  An AuthorizationPolicy is like the rule sheet at a staff door: which badge
  may do what in this department. This script reads the current
  authorization policies and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current authorization policies.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-authorization-policies.sh [OPTIONS]
  Windows       get-authorization-policies.bat [OPTIONS]
  PowerShell    .\get-authorization-policies.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --selector VALUE      Label selector, for example app=grocery-api
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./get-authorization-policies.sh --namespace demo
    ./get-authorization-policies.sh --all-namespaces --output json
  Windows
    get-authorization-policies.bat --namespace demo
    get-authorization-policies.bat --all-namespaces --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: NAMESPACE, NAME, ACTION, WORKLOAD,
  RULES, FROM, TO.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get authorizationpolicies.security.istio.io [--selector=<selector>] -o
  go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  An ALLOW policy with 0 rules matches nothing: that is how 'default deny'
  is written.
  Policies in the Istio root namespace (istio-system) apply to the whole
  mesh.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list authorizationpolicies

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
  describe-authorization-policy, check-authorization-policies,
  create-authorization-policy, generate-authorization-report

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
  docs/17-Istio-Security.md
  https://istio.io/latest/docs/concepts/security/
  https://istio.io/latest/docs/reference/config/security/request_authentication/
  https://istio.io/latest/docs/reference/config/security/authorization-policy/
  https://istio.io/latest/docs/tasks/security/authorization/authz-jwt/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg all-namespaces flag '' '' 0 'Search every namespace'
tk_arg selector value '' 'selector' 0 'Label selector, for example app=grocery-api'
tk_arg watch flag '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
tk_arg interval value '5' 'posint' 0 'Seconds between refreshes'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{or .spec.action "ALLOW"}}{{"\t"}}{{with .spec.selector}}{{range $k, $v := .matchLabels}}{{$v}} {{end}}{{else}}(all){{end}}{{"\t"}}{{if .spec.rules}}{{len .spec.rules}}{{else}}0 (matches nothing){{end}}{{"\t"}}{{range .spec.rules}}{{range .from}}{{range .source.principals}}{{.}} {{end}}{{range .source.namespaces}}ns:{{.}} {{end}}{{range .source.requestPrincipals}}jwt:{{.}} {{end}}{{end}}{{end}}{{"\t"}}{{range .spec.rules}}{{range .to}}{{range .operation.methods}}{{.}} {{end}}{{range .operation.paths}}{{.}} {{end}}{{end}}{{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rows="${TPL_rows%$'\n'}"

main() {
  local a
  a=('NAMESPACE,NAME,ACTION,WORKLOAD,RULES,FROM,TO' "${TPL_rows}" authorizationpolicies.security.istio.io)
  [ -n "${OPT_SELECTOR}" ] && a+=("--selector=${OPT_SELECTOR}")
  tk_list "${a[@]}"
}

tk_run main
