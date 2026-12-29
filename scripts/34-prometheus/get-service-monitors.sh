#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-service-monitors.sh - List ServiceMonitors - the rules that tell Prometheus which Services to scrape.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : ./get-service-monitors.sh --help
#
# Generated from registry/34-prometheus.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-service-monitors'
TK_PURPOSE='List ServiceMonitors - the rules that tell Prometheus which Services to scrape.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-service-monitors  (version 1.0.0, category 34-prometheus)

PURPOSE
  List ServiceMonitors - the rules that tell Prometheus which Services to
  scrape.

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  reads the current Prometheus metrics and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current Prometheus metrics.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-service-monitors.sh [OPTIONS]
  Windows       get-service-monitors.bat [OPTIONS]
  PowerShell    .\get-service-monitors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        MONITORING_NAMESPACE)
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
    ./get-service-monitors.sh
    ./get-service-monitors.sh --all-namespaces
    ./get-service-monitors.sh --namespace demo --output json
  Windows
    get-service-monitors.bat
    get-service-monitors.bat --all-namespaces
    get-service-monitors.bat --namespace demo --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: NAMESPACE, NAME, SELECTOR,
  ENDPOINTS, CREATED.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get servicemonitors.monitoring.coreos.com [--selector=<selector>] -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  An empty SELECTOR column means the monitor uses matchExpressions or
  selects everything in its namespaces: describe it with kubectl to see the
  details.
  Monitors only work when the Prometheus Operator is installed and selects
  them; the toolkit's installation selects monitors in every namespace.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list servicemonitors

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
  get-prometheus-targets, check-service-monitors, create-service-monitor,
  install-monitoring-config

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
  docs/27-Prometheus-Queries.md
  https://prometheus.io/docs/prometheus/latest/querying/basics/
  https://prometheus.io/docs/prometheus/latest/querying/api/
  https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack
  https://prometheus-operator.dev/docs/api-reference/api/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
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
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{range $k, $v := .spec.selector.matchLabels}}{{$k}}={{$v}} {{end}}{{"\t"}}{{range .spec.endpoints}}{{.port}}{{with .path}}{{.}}{{end}} {{end}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rows="${TPL_rows%$'\n'}"

main() {
  local a
  a=('NAMESPACE,NAME,SELECTOR,ENDPOINTS,CREATED' "${TPL_rows}" servicemonitors.monitoring.coreos.com)
  [ -n "${OPT_SELECTOR}" ] && a+=("--selector=${OPT_SELECTOR}")
  tk_list "${a[@]}"
}

tk_run main
