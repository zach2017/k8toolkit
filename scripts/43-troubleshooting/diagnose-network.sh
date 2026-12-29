#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-network.sh - Diagnose why one pod cannot reach a Service - name, endpoints, policies, mutual TLS - with a real request from a test pod.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-network.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-network'
TK_PURPOSE='Diagnose why one pod cannot reach a Service - name, endpoints, policies, mutual TLS - with a real request from a test pod.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-network  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose why one pod cannot reach a Service - name, endpoints, policies,
  mutual TLS - with a real request from a test pod.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-network.sh --service VALUE [OPTIONS]
  Windows       diagnose-network.bat --service VALUE [OPTIONS]
  PowerShell    .\diagnose-network.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to look at

OPTIONAL ARGUMENTS
  --port VALUE          Service port [default: 8080]
  --path VALUE          Path to request [default: /]
  --from-pod VALUE      Test pod to send the request from [default: profile
                        TEST_POD_NAME]
  --from-namespace VALUE
                        Namespace of the test pod (default: the Service's
                        namespace)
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
    ./diagnose-network.sh --namespace demo --service java-api-server --path /api/hello
    ./diagnose-network.sh --namespace demo --service java-api-server --port 8080 --from-pod tk-mesh-test --from-namespace demo
  Windows
    diagnose-network.bat --namespace demo --service java-api-server --path /api/hello
    diagnose-network.bat --namespace demo --service java-api-server --port 8080 --from-pod tk-mesh-test --from-namespace demo

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get service <service> -o name
  kubectl get endpointslices --selector=kubernetes.io/service-name=<service> -o go-template=<fields>
  kubectl get pod <from-pod> --namespace=<from-namespace> -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The request is a plain GET without a token. A 401 or 403 answer therefore
  proves that the network path is fine.
  Only the status code is read; the answer's content is discarded.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list service
  get, list endpointslices
  get, list pod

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
  check-service-connectivity, diagnose-service, diagnose-dns,
  check-network-policy, diagnose-mtls, deploy-mesh-test-pod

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
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
TK_HELP_EOF

tk_begin
tk_arg service value '' 'k8sname' 1 'Service to look at'
tk_arg port value '8080' 'port' 0 'Service port'
tk_arg path value '/' 'path-abs' 0 'Path to request'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod to send the request from'
tk_arg from-namespace value '' 'k8sname' 0 'Namespace of the test pod (default: the Service'\''s namespace)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_ready_endpoints <<'TK_BLOCK_EOF' || true
{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_ready_endpoints="${TPL_ready_endpoints%$'\n'}"

main() {
  [ -z "${OPT_FROM_NAMESPACE}" ] && OPT_FROM_NAMESPACE="$(tk_value 'NS')"
  tk_report 'Network diagnostic report'
  tk_field Target "${OPT_SERVICE}.$(tk_value 'NS'):${OPT_PORT}${OPT_PATH}"
  tk_field From "pod ${OPT_FROM_POD} in namespace ${OPT_FROM_NAMESPACE}"
  tk_check 'The Service exists' ok '' 6 'No such Service.' get-services kn get service "${OPT_SERVICE}" -o name
  tk_check 'The Service has a ready endpoint' nonempty '' 15 'Nobody answers behind the Service.' diagnose-service tpl "${TPL_ready_endpoints}" endpointslices "--selector=kubernetes.io/service-name=${OPT_SERVICE}"
  tk_show 'Mutual TLS mode of the target namespace' fn tk_mtls_effective "$(tk_value 'NS')"
  tk_stat 'NetworkPolicies in the target namespace' targetPolicies count kn get networkpolicies -o name
  tk_stat 'AuthorizationPolicies in the target namespace' authorizationPolicies count kn get authorizationpolicies.security.istio.io -o name
  if tk_ok k get pod "${OPT_FROM_POD}" "--namespace=${OPT_FROM_NAMESPACE}" -o name; then
    tk_check 'The request gets an HTTP answer' nomatch '^000$' 11 'No HTTP answer at all: the name does not resolve, the connection is refused or reset, or it timed out. With STRICT mutual TLS a caller WITHOUT a sidecar is reset - use deploy-mesh-test-pod.' 'diagnose-dns check-network-policy get-mtls-status' fn tk_pod_http "${OPT_FROM_NAMESPACE}" "${OPT_FROM_POD}" GET "http://${OPT_SERVICE}.$(tk_value 'NS').svc.$(tk_value 'DOMAIN'):${OPT_PORT}${OPT_PATH}"
    tk_wcheck 'The answer is not an error status' nomatch '^(4|5)[0-9][0-9]$' 20 'The network path works - the answer is an HTTP error from the mesh or the application: 401 and 403 are access rules, 404 is routing or a wrong path, 503 means no healthy backend.' 'diagnose-401 diagnose-403 diagnose-404 diagnose-503' fn tk_pod_http "${OPT_FROM_NAMESPACE}" "${OPT_FROM_POD}" GET "http://${OPT_SERVICE}.$(tk_value 'NS').svc.$(tk_value 'DOMAIN'):${OPT_PORT}${OPT_PATH}"
  else
    tk_skip 'The request gets an HTTP answer' "No test pod named ${OPT_FROM_POD} in namespace ${OPT_FROM_NAMESPACE}. Create one with deploy-curl-test-pod (outside the mesh) or deploy-mesh-test-pod (with a sidecar)."
  fi
  tk_endreport
}

tk_run main
