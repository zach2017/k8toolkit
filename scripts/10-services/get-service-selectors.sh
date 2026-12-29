#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-service-selectors.sh - Show which pod labels Services select, or list the pods one Service selects.
#
# Category  : 10-services (Services)
# Operation : read-only
# Help      : ./get-service-selectors.sh --help
#
# Generated from registry/10-services.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-service-selectors'
TK_PURPOSE='Show which pod labels Services select, or list the pods one Service selects.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-service-selectors  (version 1.0.0, category 10-services)

PURPOSE
  Show which pod labels Services select, or list the pods one Service
  selects.

SIMPLE EXPLANATION
  A Service is like the phone number of a department: you call one number
  and whoever is on duty answers. This script reads the current services and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - A Service has no endpoints and you suspect the labels do not match.
  - You want to know which pods receive the traffic of a Service.

USAGE
  Linux/macOS   ./get-service-selectors.sh [OPTIONS]
  Windows       get-service-selectors.bat [OPTIONS]
  PowerShell    .\get-service-selectors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --service VALUE       Show the pods that this Service selects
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
    ./get-service-selectors.sh --namespace demo
    ./get-service-selectors.sh --namespace demo --service grocery-api
    ./get-service-selectors.sh --all-namespaces --output csv
  Windows
    get-service-selectors.bat --namespace demo
    get-service-selectors.bat --namespace demo --service grocery-api
    get-service-selectors.bat --all-namespaces --output csv

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get service <service> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>
  kubectl get services -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A selector matches a pod only when the pod carries every listed label with
  exactly the same value.
  An empty table for --service means no pod matches: compare with get-pods
  --output json or describe-pod.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list service
  get, list pods
  get, list services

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
  get-service-endpoints, get-pods, label-namespace, diagnose-service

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
  https://kubernetes.io/docs/concepts/services-networking/service/
  https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/
  https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
============================================================
TK_HELP_EOF

tk_begin
tk_arg service value '' 'k8sname' 0 'Show the pods that this Service selects'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg all-namespaces flag '' '' 0 'Search every namespace'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_svc_selector_of <<'TK_BLOCK_EOF' || true
{{$first := true}}{{range $k, $v := .spec.selector}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
TK_BLOCK_EOF
TPL_svc_selector_of="${TPL_svc_selector_of%$'\n'}"

IFS= read -r -d '' TPL_pod_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}{{"\t"}}{{.status.phase}}{{"\t"}}{{.status.podIP}}{{"\t"}}{{.spec.nodeName}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_pod_rows="${TPL_pod_rows%$'\n'}"

IFS= read -r -d '' TPL_svc_sel_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{.spec.type}}{{"\t"}}{{range $k, $v := .spec.selector}}{{$k}}={{$v}} {{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_svc_sel_rows="${TPL_svc_sel_rows%$'\n'}"

main() {
  if [ -n "${OPT_SERVICE}" ]; then
    OPT_SEL="$(tk_get_try tpl "${TPL_svc_selector_of}" service "${OPT_SERVICE}")"
    if [ -z "${OPT_SEL}" ]; then
      tk_fail 6 "Service '${OPT_SERVICE}' was not found in namespace '$(tk_value 'NS')', or it has no selector."
    fi
    tk_note "Service '${OPT_SERVICE}' sends traffic to pods labelled: ${OPT_SEL}"
    tk_table 'NAMESPACE,POD,READY,PHASE,POD-IP,NODE' tpl "${TPL_pod_rows}" pods "--selector=${OPT_SEL}"
  else
    tk_table 'NAMESPACE,SERVICE,TYPE,SELECTOR' tpl "${TPL_svc_sel_rows}" services
  fi
}

tk_run main
