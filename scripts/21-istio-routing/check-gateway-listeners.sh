#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-gateway-listeners.sh - Check that the ingress gateway can serve its Gateways - pods ready, ports exposed, TLS Secrets present.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : read-only
# Help      : ./check-gateway-listeners.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-gateway-listeners'
TK_PURPOSE='Check that the ingress gateway can serve its Gateways - pods ready, ports exposed, TLS Secrets present.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-gateway-listeners  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Check that the ingress gateway can serve its Gateways - pods ready, ports
  exposed, TLS Secrets present.

SIMPLE EXPLANATION
  Routing rules are like the signs above the aisles: they decide which
  department a customer is sent to. This script inspects the routing rules
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-gateway-listeners.sh [OPTIONS]
  Windows       check-gateway-listeners.bat [OPTIONS]
  PowerShell    .\check-gateway-listeners.ps1 [OPTIONS]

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
    ./check-gateway-listeners.sh
    ./check-gateway-listeners.sh --namespace istio-ingress --output json
  Windows
    check-gateway-listeners.bat
    check-gateway-listeners.bat --namespace istio-ingress --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods --selector=<istio_gateway_selector> -o go-template=<fields>
  kubectl get pods --selector=<istio_gateway_selector> -o name
  kubectl get gateways.networking.istio.io -o name
  kubectl get gateways.networking.istio.io -o go-template=<fields>
  kubectl get services --selector=<istio_gateway_selector> -o go-template=<fields>
  kubectl get secret <_> -o name
  kubectl get secret <_> -o go-template=<fields>
  kubectl get events -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This check reads configuration. It does not prove that a request gets
  through: use test-gateway-route for that.
  With istioctl, get-istio-listeners --pod GATEWAY-POD shows the listeners
  the gateway really has.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list gateways
  get, list services
  get, list secret
  get, list events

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
  get-ingress-gateway-status, check-gateway-routes, check-gateway-backends,
  test-gateway-route, get-istio-listeners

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

IFS= read -r -d '' TPL_warn_events <<'TK_BLOCK_EOF' || true
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_warn_events="${TPL_warn_events%$'\n'}"

main() {
  local _i _k _v
  tk_report 'Gateway listener check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_check 'Gateway pods exist and are ready' empty '' 15 'Gateway pods are missing or not ready.' 'verify-istio-gateway get-ingress-gateway-logs' tpl "${TPL_not_ready_pods}" pods "--selector=$(tk_value 'CFG.ISTIO_GATEWAY_SELECTOR')"
  tk_check 'At least one gateway pod exists' nonempty '' 6 'No pod matches the gateway selector of the profile.' install-istio-gateway kn get pods "--selector=$(tk_value 'CFG.ISTIO_GATEWAY_SELECTOR')" -o name
  tk_check 'Gateway resources exist in the namespace' nonempty '' 6 'No Istio Gateway here: the pods accept no host.' 'install-gateway-config create-istio-gateway' kn get gateways.networking.istio.io -o name
  tk_show 'Listeners asked for (gateway: port/protocol hosts)' tpl '{{range .items}}{{$n := .metadata.name}}{{range .spec.servers}}{{$n}}: {{.port.number}}/{{.port.protocol}} {{range .hosts}}{{.}} {{end}}{{"\n"}}{{end}}{{end}}' gateways.networking.istio.io
  tk_show 'Ports of the gateway Service' tpl '{{range .items}}{{range .spec.ports}}{{.port}}->{{.targetPort}} {{end}}{{end}}' services "--selector=$(tk_value 'CFG.ISTIO_GATEWAY_SELECTOR')"
  OPT_CREDS="$(tk_get_try tpl '{{range .items}}{{range .spec.servers}}{{with .tls}}{{with .credentialName}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}' gateways.networking.istio.io)"
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    tk_check "TLS Secret ${_i} exists" ok '' 6 'A Gateway names this TLS Secret but it does not exist in the gateway namespace: that HTTPS listener is not created.' 'create-gateway-tls-secret get-secrets' kn get secret "${_i}" -o name
    tk_check "TLS Secret ${_i} is of type kubernetes.io/tls" eq kubernetes.io/tls 8 'The Secret exists but has the wrong type; it must hold tls.crt and tls.key.' create-gateway-tls-secret tpl '{{.type}}' secret "${_i}"
  done < <(tk_items "${OPT_CREDS}")
  tk_wcheck 'No warning events in the gateway namespace' empty '' 20 'There are warning events.' get-namespace-events tpl "${TPL_warn_events}" events
  tk_endreport
}

tk_run main
