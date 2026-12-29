#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-network-isolation.sh - Review how well a namespace is isolated on the network (NetworkPolicies, Istio mTLS and authorization, exposed Services).
#
# Category  : 41-security (Security Checks)
# Operation : read-only
# Help      : ./check-network-isolation.sh --help
#
# Generated from registry/41-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-network-isolation'
TK_PURPOSE='Review how well a namespace is isolated on the network (NetworkPolicies, Istio mTLS and authorization, exposed Services).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-network-isolation  (version 1.0.0, category 41-security)

PURPOSE
  Review how well a namespace is isolated on the network (NetworkPolicies,
  Istio mTLS and authorization, exposed Services).

SIMPLE EXPLANATION
  A NetworkPolicy is like a staff-only sign on a door: it says who may walk
  through and who may not. This script inspects the network policies and
  tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-network-isolation.sh [OPTIONS]
  Windows       check-network-isolation.bat [OPTIONS]
  PowerShell    .\check-network-isolation.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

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
    ./check-network-isolation.sh --namespace demo
    ./check-network-isolation.sh --namespace demo --output json
  Windows
    check-network-isolation.bat --namespace demo
    check-network-isolation.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get networkpolicies -o go-template=<fields>
  kubectl get peerauthentications.security.istio.io -o go-template=<fields>
  kubectl get authorizationpolicies.security.istio.io -o go-template=<fields>
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  UNKNOWN for the Istio lines means Istio is not installed or you may not
  read those objects.
  NetworkPolicy and Istio authorization are different layers; strong setups
  use both.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list networkpolicies
  get, list peerauthentications
  get, list authorizationpolicies
  get, list namespace
  get, list pods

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
  check-network-policy, get-mtls-status, check-authorization-policies,
  check-public-services, verify-mtls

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
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_names="${TPL_names%$'\n'}"

IFS= read -r -d '' TPL_default_deny_ingress <<'TK_BLOCK_EOF' || true
{{range .items}}{{if and (not .spec.podSelector.matchLabels) (not .spec.podSelector.matchExpressions) (not .spec.ingress)}}{{range .spec.policyTypes}}{{if eq . "Ingress"}}x{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_default_deny_ingress="${TPL_default_deny_ingress%$'\n'}"

IFS= read -r -d '' TPL_default_deny_egress <<'TK_BLOCK_EOF' || true
{{range .items}}{{if and (not .spec.podSelector.matchLabels) (not .spec.podSelector.matchExpressions) (not .spec.egress)}}{{range .spec.policyTypes}}{{if eq . "Egress"}}x{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_default_deny_egress="${TPL_default_deny_egress%$'\n'}"

IFS= read -r -d '' TPL_peer_auth <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: mode {{or .spec.mtls.mode "(inherited)"}}{{if .spec.selector}} (workload-specific){{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_peer_auth="${TPL_peer_auth%$'\n'}"

IFS= read -r -d '' TPL_authz_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}: action {{or .spec.action "ALLOW"}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_authz_names="${TPL_authz_names%$'\n'}"

IFS= read -r -d '' TPL_public_lb <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.type "LoadBalancer"}}{{$int := ""}}{{with .metadata.annotations}}{{$int = index . "service.beta.kubernetes.io/azure-load-balancer-internal"}}{{end}}{{if ne (printf "%v" $int) "true"}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .status.loadBalancer.ingress}}{{or .ip .hostname}} {{end}}ports {{range .spec.ports}}{{.port}} {{end}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_public_lb="${TPL_public_lb%$'\n'}"

IFS= read -r -d '' TPL_nodeports <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.type "NodePort"}}{{.metadata.namespace}}/{{.metadata.name}}: node ports {{range .spec.ports}}{{.nodePort}} {{end}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_nodeports="${TPL_nodeports%$'\n'}"

IFS= read -r -d '' TPL_host_access <<'TK_BLOCK_EOF' || true
{{range .items}}{{if or .spec.hostNetwork .spec.hostPID .spec.hostIPC}}{{.metadata.namespace}}/{{.metadata.name}}:{{if .spec.hostNetwork}} hostNetwork{{end}}{{if .spec.hostPID}} hostPID{{end}}{{if .spec.hostIPC}} hostIPC{{end}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_host_access="${TPL_host_access%$'\n'}"

main() {
  local _i _k _v
  tk_report 'Network isolation check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_section 'Kubernetes NetworkPolicies (layer 3/4)'
  tk_stat NetworkPolicies network_policies count tpl "${TPL_names}" networkpolicies
  tk_wcheck 'Default-deny for incoming traffic' nonempty '' 8 'Without it every pod in the cluster can open connections to the pods here.' create-network-policy tpl "${TPL_default_deny_ingress}" networkpolicies
  tk_wcheck 'Default-deny for outgoing traffic' nonempty '' 8 'Without it the pods here can connect anywhere, including the internet. (Remember to allow DNS when you add it.)' create-network-policy tpl "${TPL_default_deny_egress}" networkpolicies
  tk_section 'Istio (layer 7, only when Istio is installed)'
  tk_evidence 'PeerAuthentication (mTLS mode)' tpl "${TPL_peer_auth}" peerauthentications.security.istio.io
  tk_stat AuthorizationPolicies authorization_policies count tpl "${TPL_names}" authorizationpolicies.security.istio.io
  tk_evidence AuthorizationPolicies tpl "${TPL_authz_names}" authorizationpolicies.security.istio.io
  tk_show 'Sidecar injection label of the namespace' ctpl '{{with .metadata.labels}}istio-injection={{or (index . "istio-injection") "(not set)"}} istio.io/rev={{or (index . "istio.io/rev") "(not set)"}} dataplane-mode={{or (index . "istio.io/dataplane-mode") "(not set)"}}{{end}}' namespace "$(tk_value 'NS')"
  tk_section Exposure
  tk_wcheck 'No Service of this namespace is exposed outside the cluster' empty '' 8 'These Services are reachable from outside the cluster. Applications are normally exposed through the Istio ingress gateway instead.' 'check-public-services get-service-external-ip' join tpl "${TPL_public_lb}" services -- tpl "${TPL_nodeports}" services
  tk_wcheck 'No pod uses the node'\''s network' empty '' 8 'hostNetwork pods bypass NetworkPolicies and the mesh.' get-host-network-pods tpl "${TPL_host_access}" pods
  tk_infoline 'Policies are rules on paper until the network plugin enforces them. Prove the behaviour with deploy-nonmesh-test-pod and check-service-connectivity, or with verify-mtls.'
  tk_endreport
}

tk_run main
