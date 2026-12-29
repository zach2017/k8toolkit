#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-service-routing.sh - Follow the chain Service -> selector -> endpoints -> pod ports and show where it breaks.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : ./check-service-routing.sh --help
#
# Generated from registry/11-networking.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-service-routing'
TK_PURPOSE='Follow the chain Service -> selector -> endpoints -> pod ports and show where it breaks.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-service-routing  (version 1.0.0, category 11-networking)

PURPOSE
  Follow the chain Service -> selector -> endpoints -> pod ports and show
  where it breaks.

SIMPLE EXPLANATION
  A Service is like the phone number of a department: you call one number
  and whoever is on duty answers. This script inspects the services and
  tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-service-routing.sh --service VALUE [OPTIONS]
  Windows       check-service-routing.bat --service VALUE [OPTIONS]
  PowerShell    .\check-service-routing.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./check-service-routing.sh --namespace demo --service grocery-api
    ./check-service-routing.sh --namespace demo --service grocery-api --output json
  Windows
    check-service-routing.bat --namespace demo --service grocery-api
    check-service-routing.bat --namespace demo --service grocery-api --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get service <service> -o name
  kubectl get service <service> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>
  kubectl get endpointslices --selector=kubernetes.io/service-name=<service> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Container port declarations are informational in Kubernetes: a container
  may listen on a port it does not declare. When in doubt test with
  check-service-connectivity.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list service
  get, list pods
  get, list endpointslices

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

RELATED SCRIPTS
  get-service-status, check-service-connectivity, get-service-endpoints,
  diagnose-service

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
tk_arg service value '' 'k8sname' 1 'Service name'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_svc_port_lines <<'TK_BLOCK_EOF' || true
{{range .spec.ports}}{{or .name "(unnamed)"}}: service port {{.port}} -> pod port {{.targetPort}}/{{.protocol}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_svc_port_lines="${TPL_svc_port_lines%$'\n'}"

IFS= read -r -d '' TPL_svc_selector_of <<'TK_BLOCK_EOF' || true
{{$first := true}}{{range $k, $v := .spec.selector}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
TK_BLOCK_EOF
TPL_svc_selector_of="${TPL_svc_selector_of%$'\n'}"

IFS= read -r -d '' TPL_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_names="${TPL_names%$'\n'}"

IFS= read -r -d '' TPL_container_port_lines <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{$c := .name}}{{range .ports}}{{$n}}/{{$c}}: {{or .name "-"}} {{.containerPort}}/{{or .protocol "TCP"}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_container_port_lines="${TPL_container_port_lines%$'\n'}"

IFS= read -r -d '' TPL_ready_addresses <<'TK_BLOCK_EOF' || true
{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_ready_addresses="${TPL_ready_addresses%$'\n'}"

main() {
  local _i _k _v
  tk_report 'Service routing check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Service "${OPT_SERVICE}"
  tk_check '1. The Service exists' ok '' 6 'No Service with this name in the namespace.' get-services kn get service "${OPT_SERVICE}" -o name
  tk_evidence 'Service ports' tpl "${TPL_svc_port_lines}" service "${OPT_SERVICE}"
  OPT_SEL="$(tk_get_try tpl "${TPL_svc_selector_of}" service "${OPT_SERVICE}")"
  if [ -n "${OPT_SEL}" ]; then
    tk_field Selector "${OPT_SEL}"
    tk_check '2. The selector matches pods' nonempty '' 15 'No pod has these labels. Fix the Service selector or the pod labels.' 'get-service-selectors get-pods' tpl "${TPL_names}" pods "--selector=${OPT_SEL}"
    tk_evidence 'Ports declared by the selected pods' tpl "${TPL_container_port_lines}" pods "--selector=${OPT_SEL}"
    tk_check '3. At least one endpoint is ready' nonempty '' 15 'Pods match but none is Ready, so the Service sends traffic nowhere.' 'get-unhealthy-pods check-deployment-readiness diagnose-probe-failure' tpl "${TPL_ready_addresses}" endpointslices "--selector=kubernetes.io/service-name=${OPT_SERVICE}"
    tk_infoline '4. Compare '\''pod port'\'' above with the ports the containers declare. A Service pointing at a port nobody listens on gives '\''connection refused'\''.'
  else
    tk_skip '2-4. Selector, pods and endpoints' 'the Service has no selector'
  fi
  tk_endreport
}

tk_run main
