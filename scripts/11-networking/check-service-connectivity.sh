#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-service-connectivity.sh - Test from inside the cluster that a Service name resolves, its port accepts connections and it answers HTTP.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : ./check-service-connectivity.sh --help
#
# Generated from registry/11-networking.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-service-connectivity'
TK_PURPOSE='Test from inside the cluster that a Service name resolves, its port accepts connections and it answers HTTP.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-service-connectivity  (version 1.0.0, category 11-networking)

PURPOSE
  Test from inside the cluster that a Service name resolves, its port
  accepts connections and it answers HTTP.

SIMPLE EXPLANATION
  This script walks the path a real client takes: look the name up in the
  phone book (DNS), ring the number (TCP), and say hello (HTTP). It tells
  you at which of the three steps the call fails. The call is made from a
  small test pod, so it sees the network exactly as your applications do.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-service-connectivity.sh --service VALUE [OPTIONS]
  Windows       check-service-connectivity.bat --service VALUE [OPTIONS]
  PowerShell    .\check-service-connectivity.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to reach

OPTIONAL ARGUMENTS
  --target-namespace VALUE
                        Namespace of the Service (default: the namespace of
                        the test pod)
  --port VALUE          Service port (default: the first port of the
                        Service)
  --scheme VALUE        Protocol to test; tcp only opens a connection
                        [default: http]
  --path VALUE          HTTP path to request [default: /]
  --from-pod VALUE      Test pod to run the check from (create it with
                        deploy-curl-test-pod) [default: profile
                        TEST_POD_NAME]
  --max-time VALUE      Seconds to wait for an answer [default: 10]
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
    ./check-service-connectivity.sh --namespace demo --service grocery-api
    ./check-service-connectivity.sh --namespace demo --service postgresql --target-namespace database --port 5432 --scheme tcp
    ./check-service-connectivity.sh --namespace demo --service java-api-server --port 8080 --path /actuator/health --output json
  Windows
    check-service-connectivity.bat --namespace demo --service grocery-api
    check-service-connectivity.bat --namespace demo --service postgresql --target-namespace database --port 5432 --scheme tcp
    check-service-connectivity.bat --namespace demo --service java-api-server --port 8080 --path /actuator/health --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get service <service> --namespace=<target-namespace> -o go-template=<fields>
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl exec <from-pod> -- sh -c getent hosts $0 || nslookup $0 <host>
  kubectl exec <from-pod> -- nc -z -w 5 <host> <port>
  kubectl exec <from-pod> -- curl -sS -o /dev/null -m <max-time> [--insecure] -w HTTP %{http_code}
  in %{time_total}s from %{remote_ip} <scheme>://<host>:<port><path>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The test runs inside the toolkit test pod, not from your computer. Its
  namespace decides which NetworkPolicies and which mTLS rules apply.
  For https the certificate is NOT verified here (the test only proves that
  something answers). Use check-https-endpoint or validate-tls-endpoint to
  check certificates.
  An HTTP 401, 403 or 404 still proves connectivity. It does not prove that
  mTLS is active.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get pods, services
  create pods/exec (in the namespace of the test pod)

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
  deploy-curl-test-pod, check-dns-resolution, check-tcp-port,
  diagnose-service, verify-mtls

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
tk_arg service value '' 'k8sname' 1 'Service to reach'
tk_arg target-namespace value '' 'label' 0 'Namespace of the Service (default: the namespace of the test pod)'
tk_arg port value '' 'port' 0 'Service port (default: the first port of the Service)'
tk_arg scheme value 'http' 'enum:http,https,tcp' 0 'Protocol to test; tcp only opens a connection'
tk_arg path value '/' 'path-abs' 0 'HTTP path to request'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod to run the check from (create it with deploy-curl-test-pod)'
tk_arg max-time value '10' 'posint' 0 'Seconds to wait for an answer'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_pod_ready <<'TK_BLOCK_EOF' || true
{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_pod_ready="${TPL_pod_ready%$'\n'}"

main() {
  local a _i _k _v
  [ -z "${OPT_TARGET_NAMESPACE}" ] && OPT_TARGET_NAMESPACE="$(tk_value 'NS')"
  if [ -z "${OPT_PORT}" ]; then
    OPT_PORT="$(tk_get ktpl '{{(index .spec.ports 0).port}}' get service "${OPT_SERVICE}" "--namespace=${OPT_TARGET_NAMESPACE}")" || exit $?
  fi
  OPT_HOST="${OPT_SERVICE}.${OPT_TARGET_NAMESPACE}.svc.$(tk_value 'DOMAIN')"
  if [ "${OPT_SCHEME}" = https ]; then
    OPT_TLS_SKIP=true
  fi
  tk_report 'Service connectivity check'
  tk_field From "pod ${OPT_FROM_POD} in namespace $(tk_value 'NS')"
  tk_field To "${OPT_SCHEME}://${OPT_HOST}:${OPT_PORT}"
  tk_check 'The test pod is Ready' eq True 6 'The test pod is missing or not Ready. Create it first with deploy-curl-test-pod (it removes itself after one hour).' 'deploy-curl-test-pod get-pod-status' tpl "${TPL_pod_ready}" pod "${OPT_FROM_POD}"
  tk_check 'The Service name resolves (DNS)' ok '' 15 'The name could not be turned into an address from inside the cluster.' 'check-dns-resolution check-core-dns get-service-dns' px "${OPT_FROM_POD}" sh -c 'getent hosts $0 || nslookup $0' "${OPT_HOST}"
  tk_check 'The port accepts TCP connections' ok '' 15 'Nothing answered on the port. Typical reasons: no ready endpoints, a wrong targetPort, a NetworkPolicy, or STRICT mTLS when the test pod is outside the mesh.' 'get-service-status get-service-endpoints check-network-policy get-mtls-status' px "${OPT_FROM_POD}" nc -z -w 5 "${OPT_HOST}" "${OPT_PORT}"
  if [ "${OPT_SCHEME}" != tcp ]; then
    a=('An HTTP request gets an answer (any status code)' ok '' 15 'A TCP connection opened but no valid HTTP answer came back. Check the scheme (http or https), the port name and, with Istio, the mTLS mode.' 'check-http-endpoint get-service-ports diagnose-503' px "${OPT_FROM_POD}" curl -sS -o /dev/null -m "${OPT_MAX_TIME}")
    [ -n "${OPT_TLS_SKIP}" ] && a+=(--insecure)
    a+=(-w)
    a+=('HTTP %{http_code} in %{time_total}s from %{remote_ip}')
    a+=("${OPT_SCHEME}://${OPT_HOST}:${OPT_PORT}${OPT_PATH}")
    tk_check "${a[@]}"
  fi
  tk_endreport
}

tk_run main
