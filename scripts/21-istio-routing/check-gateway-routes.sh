#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-gateway-routes.sh - Check that every VirtualService points to a gateway that exists and that serves the route's hosts.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : read-only
# Help      : ./check-gateway-routes.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-gateway-routes'
TK_PURPOSE='Check that every VirtualService points to a gateway that exists and that serves the route'\''s hosts.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-gateway-routes  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Check that every VirtualService points to a gateway that exists and that
  serves the route's hosts.

SIMPLE EXPLANATION
  A route only works when the door (Gateway) and the directory entry
  (VirtualService) name the same host. This check compares the two lists.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-gateway-routes.sh [OPTIONS]
  Windows       check-gateway-routes.bat [OPTIONS]
  PowerShell    .\check-gateway-routes.ps1 [OPTIONS]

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
    ./check-gateway-routes.sh --all-namespaces
    ./check-gateway-routes.sh --namespace demo
  Windows
    check-gateway-routes.bat --all-namespaces
    check-gateway-routes.bat --namespace demo

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get virtualservices.networking.istio.io --all-namespaces -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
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
  check-gateway-listeners, check-gateway-backends, check-route-conflicts,
  diagnose-404, analyze-istio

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
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_report 'Gateway route check'
  tk_check 'VirtualServices exist' nonempty '' 6 'No VirtualService found: the gateway has nothing to route (every request gets HTTP 404).' 'install-istio-routing create-virtual-service' k get virtualservices.networking.istio.io --all-namespaces -o name
  tk_check 'Every route'\''s gateway exists and serves the route'\''s hosts' empty '' 8 'Routes that cannot work. A host must be listed in the Gateway AND in the VirtualService, and the gateway reference must be NAMESPACE/NAME (or NAME for the same namespace).' 'get-istio-gateways get-virtual-services describe-virtual-service' fn tk_route_gateway_problems
  tk_wcheck 'No host is claimed by more than one VirtualService' empty '' 20 'Several VirtualServices claim the same host. On a gateway Istio merges them, and overlapping matches apply in an unpredictable order; inside the mesh only one of them is used.' check-route-conflicts fn tk_route_conflicts
  tk_endreport
}

tk_run main
