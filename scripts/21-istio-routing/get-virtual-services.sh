#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-virtual-services.sh - List VirtualServices with hosts, gateways, destinations (with weights) and timeouts.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : read-only
# Help      : ./get-virtual-services.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-virtual-services'
TK_PURPOSE='List VirtualServices with hosts, gateways, destinations (with weights) and timeouts.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-virtual-services  (version 1.0.0, category 21-istio-routing)

PURPOSE
  List VirtualServices with hosts, gateways, destinations (with weights) and
  timeouts.

SIMPLE EXPLANATION
  Routing rules are like the signs above the aisles: they decide which
  department a customer is sent to. This script reads the current routing
  rules and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current routing rules.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-virtual-services.sh [OPTIONS]
  Windows       get-virtual-services.bat [OPTIONS]
  PowerShell    .\get-virtual-services.ps1 [OPTIONS]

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
    ./get-virtual-services.sh --namespace demo
    ./get-virtual-services.sh --all-namespaces --output json
  Windows
    get-virtual-services.bat --namespace demo
    get-virtual-services.bat --all-namespaces --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: NAMESPACE, NAME, HOSTS, GATEWAYS,
  DESTINATIONS, TIMEOUT, CREATED.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get virtualservices.networking.istio.io [--selector=<selector>] -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list virtualservices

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
  describe-virtual-service, create-virtual-service, check-gateway-routes,
  check-route-conflicts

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
  docs/16-Istio-Routing.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/reference/config/networking/destination-rule/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/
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
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{range $i, $e := .spec.hosts}}{{if $i}},{{end}}{{$e}}{{end}}{{"\t"}}{{if .spec.gateways}}{{range $i, $e := .spec.gateways}}{{if $i}},{{end}}{{$e}}{{end}}{{else}}mesh{{end}}{{"\t"}}{{range .spec.http}}{{range .route}}{{.destination.host}}{{with .destination.subset}}/{{.}}{{end}}{{with .weight}}({{.}}%){{end}} {{end}}{{end}}{{"\t"}}{{range .spec.http}}{{with .timeout}}{{.}} {{end}}{{end}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rows="${TPL_rows%$'\n'}"

main() {
  local a
  a=('NAMESPACE,NAME,HOSTS,GATEWAYS,DESTINATIONS,TIMEOUT,CREATED' "${TPL_rows}" virtualservices.networking.istio.io)
  [ -n "${OPT_SELECTOR}" ] && a+=("--selector=${OPT_SELECTOR}")
  tk_list "${a[@]}"
}

tk_run main
