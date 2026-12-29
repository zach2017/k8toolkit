#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-namespace-resources.sh - List the workloads, services, configuration and storage objects in a namespace.
#
# Category  : 04-namespaces (Namespace Management)
# Operation : read-only
# Help      : ./get-namespace-resources.sh --help
#
# Generated from registry/04-namespaces.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-namespace-resources'
TK_PURPOSE='List the workloads, services, configuration and storage objects in a namespace.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-namespace-resources  (version 1.0.0, category 04-namespaces)

PURPOSE
  List the workloads, services, configuration and storage objects in a
  namespace.

SIMPLE EXPLANATION
  A namespace is like one department of the store (bakery, dairy): the same
  building, but its own shelves and its own staff list. This script reads
  the current namespaces and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current namespaces.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-namespace-resources.sh [OPTIONS]
  Windows       get-namespace-resources.bat [OPTIONS]
  PowerShell    .\get-namespace-resources.ps1 [OPTIONS]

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
    ./get-namespace-resources.sh --namespace demo
    ./get-namespace-resources.sh --namespace demo --output json
  Windows
    get-namespace-resources.bat --namespace demo
    get-namespace-resources.bat --namespace demo --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: KIND, NAMESPACE, NAME, AGE,
  MANAGED-BY.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get
  deployments,statefulsets,daemonsets,jobs,cronjobs,services,ingresses,configmaps,persistentvolumeclaims,serviceaccounts,networkpolicies,horizontalpodautoscalers
  [--selector=<selector>] -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Secrets are left out on purpose. Use get-secrets to list their names.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list
  deployments,statefulsets,daemonsets,jobs,cronjobs,services,ingresses,configmaps,persistentvolumeclaims,serviceaccounts,networkpolicies,horizontalpodautoscalers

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
  get-namespace-status, get-cluster-inventory, backup-namespace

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/
  https://kubernetes.io/docs/concepts/policy/resource-quotas/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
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
{{range .items}}{{.kind}}{{"\t"}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\t"}}{{with .metadata.labels}}{{index . "app.kubernetes.io/managed-by"}}{{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rows="${TPL_rows%$'\n'}"

main() {
  local a
  a=('KIND,NAMESPACE,NAME,AGE:age,MANAGED-BY' "${TPL_rows}" 'deployments,statefulsets,daemonsets,jobs,cronjobs,services,ingresses,configmaps,persistentvolumeclaims,serviceaccounts,networkpolicies,horizontalpodautoscalers')
  [ -n "${OPT_SELECTOR}" ] && a+=("--selector=${OPT_SELECTOR}")
  tk_list "${a[@]}"
}

tk_run main
