#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# test-mtls-success.sh - Positive test: a caller INSIDE the mesh reaches a Service (the connection that must work).
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : ./test-mtls-success.sh --help
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='test-mtls-success'
TK_PURPOSE='Positive test: a caller INSIDE the mesh reaches a Service (the connection that must work).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  test-mtls-success  (version 1.0.0, category 23-mtls)

PURPOSE
  Positive test: a caller INSIDE the mesh reaches a Service (the connection
  that must work).

SIMPLE EXPLANATION
  mTLS is like two employees who both show their staff badges before they
  hand anything over, and then speak in a code nobody else understands. This
  script runs a controlled experiment against the mTLS settings and reports
  whether the result matches what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-mtls-success.sh --service VALUE [OPTIONS]
  Windows       test-mtls-success.bat --service VALUE [OPTIONS]
  PowerShell    .\test-mtls-success.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to call

OPTIONAL ARGUMENTS
  --target-namespace VALUE
                        Namespace of the Service (default: the namespace of
                        the test pod)
  --port VALUE          Service port [default: 8080]
  --path VALUE          Path to request [default: /]
  --from-pod VALUE      Test pod WITH a sidecar (deploy-mesh-test-pod)
                        [default: tk-mesh-test]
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
    ./test-mtls-success.sh --namespace demo --service java-api-server --path /api/hello
  Windows
    test-mtls-success.bat --namespace demo --service java-api-server --path /api/hello

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A status such as 401 or 403 still counts: the CONNECTION worked, which is
  what this test is about. Authorization is tested by
  test-authorization-policy.
  This test alone proves little: in PERMISSIVE mode it passes without any
  encryption. Its partner test-mtls-rejection provides the proof.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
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
  test-mtls-rejection, verify-mtls, deploy-mesh-test-pod,
  test-authorization-policy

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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
TK_HELP_EOF

tk_begin
tk_arg service value '' 'k8sname' 1 'Service to call'
tk_arg target-namespace value '' 'label' 0 'Namespace of the Service (default: the namespace of the test pod)'
tk_arg port value '8080' 'port' 0 'Service port'
tk_arg path value '/' 'path-abs' 0 'Path to request'
tk_arg from-pod value 'tk-mesh-test' 'k8sname' 0 'Test pod WITH a sidecar (deploy-mesh-test-pod)'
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
  [ -z "${OPT_TARGET_NAMESPACE}" ] && OPT_TARGET_NAMESPACE="$(tk_value 'NS')"
  OPT_URL="http://${OPT_SERVICE}.${OPT_TARGET_NAMESPACE}.svc.$(tk_value 'DOMAIN'):${OPT_PORT}${OPT_PATH}"
  tk_report 'Mutual TLS positive test'
  tk_field From "pod ${OPT_FROM_POD} in namespace $(tk_value 'NS') (inside the mesh)"
  tk_field Request "GET ${OPT_URL}"
  tk_check 'The test pod is Ready' eq True 6 'The test pod is missing or not Ready. Create it with deploy-mesh-test-pod.' deploy-mesh-test-pod tpl "${TPL_pod_ready}" pod "${OPT_FROM_POD}"
  tk_check 'The test pod has a sidecar (a mesh identity)' nonempty '' 8 'The test pod has no istio-proxy container, so this would not be a mesh call.' 'deploy-mesh-test-pod check-sidecar-injection' tpl '{{range .spec.containers}}{{if eq .name "istio-proxy"}}yes{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}yes{{end}}{{end}}' pod "${OPT_FROM_POD}"
  tk_check 'The Service answers the mesh caller (any HTTP status)' match '^[1-5][0-9][0-9]$' 15 'No HTTP answer for a caller inside the mesh. With STRICT mutual TLS this points to a caller without a valid certificate, a DestinationRule that disables TLS, or a Service without endpoints.' 'diagnose-mtls get-destination-rule-tls get-service-endpoints' fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_URL}" '' "${OPT_MAX_TIME}"
  tk_endreport
}

tk_run main
