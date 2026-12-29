#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-cluster-health.sh - Check the health endpoints of the API server, the nodes and the core add-ons.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : ./get-cluster-health.sh --help
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-cluster-health'
TK_PURPOSE='Check the health endpoints of the API server, the nodes and the core add-ons.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-cluster-health  (version 1.0.0, category 02-cluster)

PURPOSE
  Check the health endpoints of the API server, the nodes and the core
  add-ons.

SIMPLE EXPLANATION
  A cluster is like the whole grocery store: many departments working
  together under one roof. This script reads the current cluster parts and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current cluster parts.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-health.sh [OPTIONS]
  Windows       get-cluster-health.bat [OPTIONS]
  PowerShell    .\get-cluster-health.ps1 [OPTIONS]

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
    ./get-cluster-health.sh
    ./get-cluster-health.sh --output json
  Windows
    get-cluster-health.bat
    get-cluster-health.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz
  kubectl get --raw=/livez
  kubectl get nodes -o go-template=<fields>
  kubectl get apiservices -o go-template=<fields>
  kubectl get deployments --all-namespaces -o go-template=<fields>
  kubectl get pods --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get on the non-resource URL /readyz
  get on the non-resource URL /livez
  get, list nodes
  get, list apiservices
  get, list deployments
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
  get-cluster-status, get-control-plane-status, watch-cluster-health,
  diagnose-cluster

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/overview/components/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/
  https://kubernetes.io/docs/reference/using-api/health-checks/
============================================================
TK_HELP_EOF

tk_begin
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_notready_nodes <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_notready_nodes="${TPL_notready_nodes%$'\n'}"

IFS= read -r -d '' TPL_apiservices_bad <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Available") (ne .status "True")}}{{$n}}: {{.reason}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_apiservices_bad="${TPL_apiservices_bad%$'\n'}"

IFS= read -r -d '' TPL_deploy_unavailable <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne (or .status.availableReplicas 0) (or .spec.replicas 0)}}{{.metadata.namespace}}/{{.metadata.name}} {{or .status.availableReplicas 0}}/{{or .spec.replicas 0}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_deploy_unavailable="${TPL_deploy_unavailable%$'\n'}"

IFS= read -r -d '' TPL_restarting <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$p.metadata.namespace}}/{{$p.metadata.name}} ({{.name}}: {{.restartCount}} restarts){{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_restarting="${TPL_restarting%$'\n'}"

main() {
  tk_report 'Cluster health'
  tk_check 'API server is ready (/readyz)' ok '' 15 'The API server reports that it is not ready.' check-api-server k get --raw=/readyz
  tk_check 'API server is alive (/livez)' ok '' 15 'The API server liveness check failed.' check-api-server k get --raw=/livez
  tk_evidence 'API server checks that are not ok' fn tk_readyz_failures
  tk_check 'All nodes are Ready' empty '' 15 'At least one node is not Ready.' 'get-not-ready-nodes diagnose-node' ctpl "${TPL_notready_nodes}" nodes
  tk_wcheck 'All aggregated APIs are available' empty '' 15 'An aggregated API (for example metrics.k8s.io) is registered but not answering. kubectl may be slow and some lists fail.' 'check-metrics-server get-cluster-api-resources' ctpl "${TPL_apiservices_bad}" apiservices
  tk_wcheck 'CoreDNS deployment is available' nomatch ' 0/' 15 'Cluster DNS is down or not found by its usual label; pods cannot resolve service names.' 'check-core-dns diagnose-dns' fn tk_ready_summary kube-system deployments k8s-app=kube-dns
  tk_wcheck 'No deployments are missing replicas' empty '' 15 'Some deployments have fewer available replicas than requested.' 'get-deployments diagnose-deployment' ctpl "${TPL_deploy_unavailable}" deployments --all-namespaces
  tk_wcheck 'No containers restart frequently' empty '' 15 'Containers with more than 3 restarts are usually crashing or being killed.' 'get-pod-restarts get-crashloop-pods' ctpl "${TPL_restarting}" pods --all-namespaces
  tk_endreport
}

tk_run main
