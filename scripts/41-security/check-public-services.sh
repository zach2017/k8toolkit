#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-public-services.sh - List everything that is reachable from outside the cluster (load balancers, node ports, Ingress and gateway hosts).
#
# Category  : 41-security (Security Checks)
# Operation : read-only
# Help      : ./check-public-services.sh --help
#
# Generated from registry/41-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-public-services'
TK_PURPOSE='List everything that is reachable from outside the cluster (load balancers, node ports, Ingress and gateway hosts).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-public-services  (version 1.0.0, category 41-security)

PURPOSE
  List everything that is reachable from outside the cluster (load
  balancers, node ports, Ingress and gateway hosts).

SIMPLE EXPLANATION
  A Service is like the phone number of a department: you call one number
  and whoever is on duty answers. This script inspects the services and
  tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-public-services.sh [OPTIONS]
  Windows       check-public-services.bat [OPTIONS]
  PowerShell    .\check-public-services.ps1 [OPTIONS]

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
    ./check-public-services.sh --all-namespaces
    ./check-public-services.sh --namespace istio-ingress
    ./check-public-services.sh --all-namespaces --output json
  Windows
    check-public-services.bat --all-namespaces
    check-public-services.bat --namespace istio-ingress
    check-public-services.bat --all-namespaces --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get services -o go-template=<fields>
  kubectl get ingresses -o go-template=<fields>
  kubectl get gateways.networking.istio.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  'Public' here means reachable from outside the cluster. Whether that is
  the internet or only your company network depends on the load balancer and
  firewall.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list services
  get, list ingresses
  get, list gateways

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
  get-service-external-ip, check-loadbalancer-status, get-istio-gateways,
  check-network-isolation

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
  docs/32-Security-Best-Practices.md
  https://kubernetes.io/docs/concepts/security/pod-security-standards/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
  https://kubernetes.io/docs/concepts/security/security-checklist/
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

IFS= read -r -d '' TPL_public_lb <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.type "LoadBalancer"}}{{$int := ""}}{{with .metadata.annotations}}{{$int = index . "service.beta.kubernetes.io/azure-load-balancer-internal"}}{{end}}{{if ne (printf "%v" $int) "true"}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .status.loadBalancer.ingress}}{{or .ip .hostname}} {{end}}ports {{range .spec.ports}}{{.port}} {{end}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_public_lb="${TPL_public_lb%$'\n'}"

IFS= read -r -d '' TPL_internal_lb <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.type "LoadBalancer"}}{{$int := ""}}{{with .metadata.annotations}}{{$int = index . "service.beta.kubernetes.io/azure-load-balancer-internal"}}{{end}}{{if eq (printf "%v" $int) "true"}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .status.loadBalancer.ingress}}{{or .ip .hostname}} {{end}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_internal_lb="${TPL_internal_lb%$'\n'}"

IFS= read -r -d '' TPL_nodeports <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.type "NodePort"}}{{.metadata.namespace}}/{{.metadata.name}}: node ports {{range .spec.ports}}{{.nodePort}} {{end}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_nodeports="${TPL_nodeports%$'\n'}"

IFS= read -r -d '' TPL_ingress_hosts <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .spec.rules}}{{or .host "*"}} {{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_ingress_hosts="${TPL_ingress_hosts%$'\n'}"

IFS= read -r -d '' TPL_istio_gw_hosts <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .spec.servers}}{{range .hosts}}{{.}} {{end}}({{.port.protocol}} {{.port.number}}) {{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_istio_gw_hosts="${TPL_istio_gw_hosts%$'\n'}"

IFS= read -r -d '' TPL_wildcard_gw <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{$ns := .metadata.namespace}}{{range .spec.servers}}{{range .hosts}}{{if eq . "*"}}{{$ns}}/{{$n}} accepts every host name{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_wildcard_gw="${TPL_wildcard_gw%$'\n'}"

main() {
  local _i _k _v
  tk_report 'Public exposure check'
  tk_field Scope "$(tk_value 'NS')"
  tk_wcheck 'No LoadBalancer Service with a public address' empty '' 8 'These Services have (or will get) an address outside the cluster. One public entry point - the ingress gateway - is normal; anything else deserves a reason.' 'get-service-external-ip get-ingress-gateway-status' tpl "${TPL_public_lb}" services
  tk_evidence 'Internal load balancers (private address only)' tpl "${TPL_internal_lb}" services
  tk_wcheck 'No NodePort Service' empty '' 8 'NodePort Services open a port on every node.' 'get-service-external-ip update-service' tpl "${TPL_nodeports}" services
  tk_evidence 'Ingress hosts' tpl "${TPL_ingress_hosts}" ingresses
  tk_evidence 'Istio Gateway hosts' tpl "${TPL_istio_gw_hosts}" gateways.networking.istio.io
  tk_wcheck 'No Istio Gateway accepts every host name (*)' empty '' 8 'A wildcard host answers for any name that reaches the gateway. List the real host names instead.' 'get-istio-gateways check-gateway-routes' tpl "${TPL_wildcard_gw}" gateways.networking.istio.io
  tk_infoline 'Administration UIs (Grafana, Kiali, Prometheus, the Keycloak admin console) should not be on this list. Use the port-forward-* scripts to reach them.'
  tk_endreport
}

tk_run main
