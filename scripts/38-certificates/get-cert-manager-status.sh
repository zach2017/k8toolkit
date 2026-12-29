#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-cert-manager-status.sh - Show the state of cert-manager - its three components, CRDs, issuers and certificates that are not ready.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : read-only
# Help      : ./get-cert-manager-status.sh --help
#
# Generated from registry/38-certificates.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-cert-manager-status'
TK_PURPOSE='Show the state of cert-manager - its three components, CRDs, issuers and certificates that are not ready.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-cert-manager-status  (version 1.0.0, category 38-certificates)

PURPOSE
  Show the state of cert-manager - its three components, CRDs, issuers and
  certificates that are not ready.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script reads the current
  certificates and shows them, so you can see what exists and how it is
  doing.

WHEN TO USE
  - You want to see the current certificates.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cert-manager-status.sh [OPTIONS]
  Windows       get-cert-manager-status.bat [OPTIONS]
  PowerShell    .\get-cert-manager-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./get-cert-manager-status.sh
    ./get-cert-manager-status.sh --output json
  Windows
    get-cert-manager-status.bat
    get-cert-manager-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get customresourcedefinition certificates.cert-manager.io -o name
  kubectl get deployments --all-namespaces --selector=app.kubernetes.io/instance=<release> -o
  go-template=<fields>
  kubectl get clusterissuers.cert-manager.io -o go-template=<fields>
  kubectl get certificates.cert-manager.io --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, list deployments
  get, list clusterissuers
  get, list certificates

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
  install-cert-manager, get-certificates, get-cluster-issuers, get-issuers,
  check-certificate-expiration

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
  docs/30-Certificate-Management.md
  https://cert-manager.io/docs/
  https://cert-manager.io/docs/usage/certificate/
  https://cert-manager.io/docs/configuration/ca/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/secure-ingress/
============================================================
TK_HELP_EOF

tk_begin
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_lreport 'cert-manager status'
  tk_show Installation fn tk_component_state cert-manager
  tk_check 'The Certificate CRD is installed' ok '' 6 'cert-manager is not installed.' install-cert-manager k get customresourcedefinition certificates.cert-manager.io -o name
  tk_check 'Every cert-manager Deployment is ready' empty '' 15 'cert-manager components that are not ready (controller, webhook or cainjector).' 'get-pod-logs describe-pod' ctpl '{{if not .items}}no cert-manager Deployment found{{"\n"}}{{end}}{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.namespace}}/{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}' deployments --all-namespaces "--selector=app.kubernetes.io/instance=$(tk_value 'VER.cert_manager.release')"
  tk_show Images ctpl '{{range .items}}{{range .spec.template.spec.containers}}{{.image}} {{end}}{{end}}' deployments --all-namespaces "--selector=app.kubernetes.io/instance=$(tk_value 'VER.cert_manager.release')"
  tk_stat ClusterIssuers clusterIssuers count k get clusterissuers.cert-manager.io -o name
  tk_stat 'Issuers (all namespaces)' issuers count k get issuers.cert-manager.io --all-namespaces -o name
  tk_stat 'Certificates (all namespaces)' certificates count k get certificates.cert-manager.io --all-namespaces -o name
  tk_check 'Every ClusterIssuer is ready' empty '' 15 'ClusterIssuers that cannot issue certificates.' get-cluster-issuers ctpl '{{range .items}}{{$n := .metadata.name}}{{$r := "Unknown"}}{{$m := "no status yet"}}{{range .status.conditions}}{{if eq .type "Ready"}}{{$r = .status}}{{$m = .message}}{{end}}{{end}}{{if ne $r "True"}}{{$n}}: {{$m}}{{"\n"}}{{end}}{{end}}' clusterissuers.cert-manager.io
  tk_check 'Every Certificate is ready' empty '' 15 'Certificates that are not issued or not renewed.' 'get-certificates describe-certificate' ctpl '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{$r := "Unknown"}}{{$m := "no status yet"}}{{range .status.conditions}}{{if eq .type "Ready"}}{{$r = .status}}{{$m = .message}}{{end}}{{end}}{{if ne $r "True"}}{{$n}}: {{$m}}{{"\n"}}{{end}}{{end}}' certificates.cert-manager.io --all-namespaces
  tk_endreport
}

tk_run main
