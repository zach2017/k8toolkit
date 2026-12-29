#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-cluster-status.sh - Show a one-screen summary of the cluster (version, nodes, workloads, pods and warnings).
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : ./get-cluster-status.sh --help
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-cluster-status'
TK_PURPOSE='Show a one-screen summary of the cluster (version, nodes, workloads, pods and warnings).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-cluster-status  (version 1.0.0, category 02-cluster)

PURPOSE
  Show a one-screen summary of the cluster (version, nodes, workloads, pods
  and warnings).

SIMPLE EXPLANATION
  A cluster is like the whole grocery store: many departments working
  together under one roof. This script reads the current cluster parts and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current cluster parts.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-status.sh [OPTIONS]
  Windows       get-cluster-status.bat [OPTIONS]
  PowerShell    .\get-cluster-status.ps1 [OPTIONS]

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
    ./get-cluster-status.sh --context kind-demo-cluster
    ./get-cluster-status.sh --output json
  Windows
    get-cluster-status.bat --context kind-demo-cluster
    get-cluster-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get nodes -o go-template=<fields>
  kubectl get pods --all-namespaces --field-selector=status.phase=Pending -o go-template=<fields>
  kubectl get pods --all-namespaces --field-selector=status.phase=Failed -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list nodes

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
  get-cluster-health, generate-cluster-report, get-nodes, get-unhealthy-pods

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

IFS= read -r -d '' TPL_one_per_item <<'TK_BLOCK_EOF' || true
{{range .items}}x{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_one_per_item="${TPL_one_per_item%$'\n'}"

IFS= read -r -d '' TPL_ready_nodes <<'TK_BLOCK_EOF' || true
{{range .items}}{{range .status.conditions}}{{if and (eq .type "Ready") (eq .status "True")}}x{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_ready_nodes="${TPL_ready_nodes%$'\n'}"

IFS= read -r -d '' TPL_notready_nodes <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_notready_nodes="${TPL_notready_nodes%$'\n'}"

main() {
  local _i _k _v
  tk_report 'Cluster status'
  tk_show 'Cluster address' fn tk_server_url
  tk_stat 'Kubernetes version' kubernetesVersion fn tk_k8s_server_version
  tk_stat Nodes nodes count ctpl "${TPL_one_per_item}" nodes
  tk_stat 'Ready nodes' readyNodes count ctpl "${TPL_ready_nodes}" nodes
  tk_stat Namespaces namespaces count ctpl "${TPL_one_per_item}" namespaces
  tk_stat Deployments deployments count ctpl "${TPL_one_per_item}" deployments --all-namespaces
  tk_stat 'Running pods' runningPods count ctpl "${TPL_one_per_item}" pods --all-namespaces --field-selector=status.phase=Running
  tk_stat 'Pending pods' pendingPods count ctpl "${TPL_one_per_item}" pods --all-namespaces --field-selector=status.phase=Pending
  tk_stat 'Failed pods' failedPods count ctpl "${TPL_one_per_item}" pods --all-namespaces --field-selector=status.phase=Failed
  tk_stat 'Warning events (last hour)' warningEvents count ctpl "${TPL_one_per_item}" events --all-namespaces --field-selector=type=Warning
  tk_wcheck 'All nodes are Ready' empty '' 15 'At least one node is not Ready. Pods on it may be unreachable or get rescheduled.' 'get-not-ready-nodes diagnose-node' ctpl "${TPL_notready_nodes}" nodes
  tk_wcheck 'No pods are Pending' eq 0 15 'Pending pods are waiting for a node, a volume or an image.' 'get-pending-pods diagnose-pending-pod' count ctpl "${TPL_one_per_item}" pods --all-namespaces --field-selector=status.phase=Pending
  tk_wcheck 'No pods are Failed' eq 0 15 'Failed pods stopped with an error.' 'get-failed-pods get-pod-errors' count ctpl "${TPL_one_per_item}" pods --all-namespaces --field-selector=status.phase=Failed
  tk_endreport
}

tk_run main
