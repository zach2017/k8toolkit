#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-loadbalancer-status.sh - Check that LoadBalancer Services received an external address and show related events.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : ./check-loadbalancer-status.sh --help
#
# Generated from registry/11-networking.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-loadbalancer-status'
TK_PURPOSE='Check that LoadBalancer Services received an external address and show related events.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-loadbalancer-status  (version 1.0.0, category 11-networking)

PURPOSE
  Check that LoadBalancer Services received an external address and show
  related events.

SIMPLE EXPLANATION
  A Service is like the phone number of a department: you call one number
  and whoever is on duty answers. This script inspects the services and
  tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-loadbalancer-status.sh [OPTIONS]
  Windows       check-loadbalancer-status.bat [OPTIONS]
  PowerShell    .\check-loadbalancer-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./check-loadbalancer-status.sh --all-namespaces
    ./check-loadbalancer-status.sh --namespace istio-ingress
    ./check-loadbalancer-status.sh --all-namespaces --output json
  Windows
    check-loadbalancer-status.bat --all-namespaces
    check-loadbalancer-status.bat --namespace istio-ingress
    check-loadbalancer-status.bat --all-namespaces --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get services -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  On Docker Desktop a LoadBalancer Service is published on localhost.
  A pending address is the usual reason why the ingress gateway cannot be
  reached from outside.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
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
  get-service-external-ip, get-ingress-gateway-status, get-aks-loadbalancers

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/concepts/services-networking/
  https://kubernetes.io/docs/concepts/services-networking/network-policies/
  https://gateway-api.sigs.k8s.io/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg all-namespaces flag '' '' 0 'Search every namespace'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_svc_types <<'TK_BLOCK_EOF' || true
{{range .items}}{{.spec.type}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_svc_types="${TPL_svc_types%$'\n'}"

IFS= read -r -d '' TPL_lb_ready <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.type "LoadBalancer"}}{{if .status.loadBalancer.ingress}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .status.loadBalancer.ingress}}{{or .ip .hostname}} {{end}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_lb_ready="${TPL_lb_ready%$'\n'}"

IFS= read -r -d '' TPL_lb_pending <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.type "LoadBalancer"}}{{if not .status.loadBalancer.ingress}}{{.metadata.namespace}}/{{.metadata.name}}: no external address yet{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_lb_pending="${TPL_lb_pending%$'\n'}"

IFS= read -r -d '' TPL_lb_events <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .involvedObject.kind "Service"}}{{.involvedObject.name}} {{.reason}}: {{printf "%.200s" .message}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_lb_events="${TPL_lb_events%$'\n'}"

main() {
  tk_report 'Load balancer status'
  tk_field Scope "$(tk_value 'NS')"
  tk_stat 'LoadBalancer Services' loadbalancer_services count grep '^LoadBalancer' tpl "${TPL_svc_types}" services
  tk_evidence 'Services with an external address' tpl "${TPL_lb_ready}" services
  tk_wcheck 'No LoadBalancer Service is waiting for an address' empty '' 15 'The platform has not provided an address. On Kind this needs cloud-provider-kind, on bare metal MetalLB or similar; on AKS check quota, the subnet and the events below.' 'get-service-external-ip get-aks-loadbalancers get-ingress-gateway-status' tpl "${TPL_lb_pending}" services
  tk_evidence 'Recent warning events of Services' last 10 tpl "${TPL_lb_events}" events --field-selector=type=Warning --sort-by=.lastTimestamp
  tk_endreport
}

tk_run main
