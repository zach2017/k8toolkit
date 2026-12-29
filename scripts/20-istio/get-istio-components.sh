#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-istio-components.sh - List the Istio workloads (control plane, gateways, CNI, ztunnel) with readiness and image.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : ./get-istio-components.sh --help
#
# Generated from registry/20-istio.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-istio-components'
TK_PURPOSE='List the Istio workloads (control plane, gateways, CNI, ztunnel) with readiness and image.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-istio-components  (version 1.0.0, category 20-istio)

PURPOSE
  List the Istio workloads (control plane, gateways, CNI, ztunnel) with
  readiness and image.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script reads the current Istio components and shows them, so you can see
  what exists and how it is doing.

WHEN TO USE
  - You want to see the current Istio components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-istio-components.sh [OPTIONS]
  Windows       get-istio-components.bat [OPTIONS]
  PowerShell    .\get-istio-components.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./get-istio-components.sh
    ./get-istio-components.sh --output json
  Windows
    get-istio-components.bat
    get-istio-components.bat --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: NAMESPACE, KIND, NAME, READY,
  REVISION, IMAGE.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get deployments,daemonsets --all-namespaces --selector=app in
  (istiod,istio-ingressgateway,istio-egressgateway,istio-cni-node,ztunnel,aks-istio-ingressgateway-external,aks-istio-ingressgateway-internal)
  -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A gateway installed under another name is not listed here; see
  get-ingress-gateway-status, which uses the selector from your profile.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployments,daemonsets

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
  get-istio-status, get-istio-version, get-ingress-gateway-status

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
  docs/15-Istio-Installation.md
  https://istio.io/latest/docs/setup/install/helm/
  https://istio.io/latest/docs/setup/upgrade/helm/
  https://istio.io/latest/docs/releases/supported-releases/
  https://learn.microsoft.com/azure/aks/istio-about
============================================================
TK_HELP_EOF

tk_begin
tk_arg watch flag '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
tk_arg interval value '5' 'posint' 0 'Seconds between refreshes'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.kind}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{if eq .kind "Deployment"}}{{.status.readyReplicas}}/{{.spec.replicas}}{{else}}{{.status.numberReady}}/{{.status.desiredNumberScheduled}}{{end}}{{"\t"}}{{with index .metadata.labels "istio.io/rev"}}{{.}}{{end}}{{"\t"}}{{range $i, $e := .spec.template.spec.containers}}{{if $i}},{{end}}{{$e.image}}{{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rows="${TPL_rows%$'\n'}"

main() {
  tk_clist 'NAMESPACE,KIND,NAME,READY,REVISION,IMAGE' "${TPL_rows}" 'deployments,daemonsets' --all-namespaces '--selector=app in (istiod,istio-ingressgateway,istio-egressgateway,istio-cni-node,ztunnel,aks-istio-ingressgateway-external,aks-istio-ingressgateway-internal)'
}

tk_run main
