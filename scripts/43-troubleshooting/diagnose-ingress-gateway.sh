#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-ingress-gateway.sh - Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-ingress-gateway.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-ingress-gateway'
TK_PURPOSE='Diagnose the Istio ingress gateway - its pods and address, the Gateway objects, routes, backends and TLS Secrets.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-ingress-gateway  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose the Istio ingress gateway - its pods and address, the Gateway
  objects, routes, backends and TLS Secrets.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-ingress-gateway.sh [OPTIONS]
  Windows       diagnose-ingress-gateway.bat [OPTIONS]
  PowerShell    .\diagnose-ingress-gateway.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        ISTIO_GATEWAY_NAMESPACE)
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
    ./diagnose-ingress-gateway.sh
    ./diagnose-ingress-gateway.sh --output markdown
  Windows
    diagnose-ingress-gateway.bat
    diagnose-ingress-gateway.bat --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods --selector=<istio_gateway_selector> -o name
  kubectl get pods --selector=<istio_gateway_selector> -o go-template=<fields>
  kubectl get services --selector=<istio_gateway_selector> -o go-template=<fields>
  kubectl get gateways.networking.istio.io --all-namespaces -o name
  kubectl get gateways.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl get secrets -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Compare the two TLS lists: a credentialName that is not among the Secrets
  of the gateway's namespace means HTTPS fails for that host (the Secret
  must be in the namespace of the gateway PODS).
  For a live test through the gateway: test-gateway-route and
  validate-tls-endpoint.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list services
  get, list gateways
  get, list secrets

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
  get-ingress-gateway-status, check-gateway-listeners, check-gateway-routes,
  check-gateway-backends, test-gateway-route, diagnose-certificate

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
tk_arg namespace value '@CFG:ISTIO_GATEWAY_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value ISTIO_GATEWAY_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_not_ready_pods <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_not_ready_pods="${TPL_not_ready_pods%$'\n'}"

main() {
  tk_report 'Istio gateway diagnostic report'
  tk_field 'Gateway namespace' "$(tk_value 'NS')"
  tk_field 'Gateway pods are selected by' "$(tk_value 'CFG.ISTIO_GATEWAY_SELECTOR')"
  tk_check 'Gateway pods exist' nonempty '' 6 'No pod carries the gateway label in this namespace: the ingress gateway is not installed (or lives elsewhere - on AKS with the add-on: aks-istio-ingress).' 'install-istio-gateway get-ingress-gateway-status' kn get pods "--selector=$(tk_value 'CFG.ISTIO_GATEWAY_SELECTOR')" -o name
  tk_check 'Every gateway pod is ready' empty '' 15 'The gateway cannot take traffic.' 'get-ingress-gateway-logs describe-pod' tpl "${TPL_not_ready_pods}" pods "--selector=$(tk_value 'CFG.ISTIO_GATEWAY_SELECTOR')"
  tk_show 'Gateway Service (name type ports)' tpl '{{range .items}}{{.metadata.name}} {{.spec.type}} {{range .spec.ports}}{{.port}}{{with .nodePort}}:{{.}}{{end}} {{end}}{{end}}' services "--selector=$(tk_value 'CFG.ISTIO_GATEWAY_SELECTOR')"
  tk_wcheck 'The gateway has an external address' ok '' 20 'No load balancer address. On Kind and Docker Desktop that is expected: use the NodePort mapping (30080, 30443) or port-forward-ingress-gateway.' 'diagnose-loadbalancer port-forward-ingress-gateway' fn tk_gateway_address
  tk_check 'Istio Gateway objects exist' nonempty '' 6 'No Gateway object: the gateway pods listen to nothing.' 'install-gateway-config create-istio-gateway' k get gateways.networking.istio.io --all-namespaces -o name
  tk_check 'Every VirtualService names a Gateway that exists and serves its host' empty '' 8 'Routes that are attached to a missing Gateway, or to one that does not serve their host: such routes are silently ignored (HTTP 404).' 'check-gateway-routes get-virtual-services' fn tk_route_gateway_problems
  tk_check 'No host is claimed by two VirtualServices' empty '' 17 'Two routes for the same host on the same gateway: which one wins is not defined.' check-route-conflicts fn tk_route_conflicts
  tk_check 'Every route points at a Service with ready endpoints' empty '' 15 'Routes whose destination does not exist or has nobody ready (HTTP 503).' 'check-gateway-backends diagnose-503' fn tk_route_backend_problems
  tk_evidence 'TLS Secrets that Gateways refer to (gateway: credentialName)' ctpl '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .spec.servers}}{{with .tls}}{{with .credentialName}}{{$n}}: {{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}' gateways.networking.istio.io --all-namespaces
  tk_evidence 'TLS Secrets in the gateway namespace' tpl '{{range .items}}{{if eq .type "kubernetes.io/tls"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' secrets
  tk_endreport
}

tk_run main
