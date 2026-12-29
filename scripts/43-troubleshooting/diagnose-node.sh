#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-node.sh - Diagnose one node - readiness, pressure conditions, scheduling state, taints and the pods on it.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-node.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-node'
TK_PURPOSE='Diagnose one node - readiness, pressure conditions, scheduling state, taints and the pods on it.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-node  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose one node - readiness, pressure conditions, scheduling state,
  taints and the pods on it.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-node.sh --node VALUE [OPTIONS]
  Windows       diagnose-node.bat --node VALUE [OPTIONS]
  PowerShell    .\diagnose-node.ps1 --node VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --node VALUE          Node name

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
    ./diagnose-node.sh --node kind-demo-worker
    ./diagnose-node.sh --node aks-nodepool1-12345678-vmss000000 --output json
  Windows
    diagnose-node.bat --node kind-demo-worker
    diagnose-node.bat --node aks-nodepool1-12345678-vmss000000 --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get node <node> -o name
  kubectl get node <node> -o go-template=<fields>
  kubectl get pods --all-namespaces --field-selector=spec.nodeName=<node> -o go-template=<fields>
  kubectl get events --all-namespaces
  --field-selector=involvedObject.kind=Node,involvedObject.name=<node>,type=Warning -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list node
  get, list pods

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
  get-node-status, get-node-conditions, describe-node, diagnose-pending-pod,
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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
TK_HELP_EOF

tk_begin
tk_arg node value '' 'str' 1 'Node name'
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
  tk_lreport 'Node diagnostic report'
  tk_field Node "${OPT_NODE}"
  tk_check 'The node exists' ok '' 6 'No node with this name.' get-nodes k get node "${OPT_NODE}" -o name
  tk_check 'The node is Ready' eq True 15 'The kubelet does not report Ready. Usual reasons: the node is down or unreachable, the kubelet or the container runtime stopped, or the network plugin is broken.' 'get-node-conditions describe-node' ctpl '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}' node "${OPT_NODE}"
  tk_check 'No pressure condition is active' empty '' 15 'The node is short of a resource. Under memory or disk pressure the kubelet evicts pods.' 'get-node-capacity get-node-conditions' ctpl '{{range .status.conditions}}{{if and (ne .type "Ready") (eq .status "True")}}{{.type}}: {{.message}}{{"\n"}}{{end}}{{end}}' node "${OPT_NODE}"
  tk_wcheck 'The node accepts new pods (not cordoned)' empty '' 20 'The node is cordoned: running pods stay, new pods go elsewhere.' uncordon-node ctpl '{{if .spec.unschedulable}}cordoned{{end}}' node "${OPT_NODE}"
  tk_show Taints ctpl '{{range .spec.taints}}{{.key}}{{with .value}}={{.}}{{end}}:{{.effect}} {{end}}' node "${OPT_NODE}"
  tk_show 'Capacity (cpu, memory, pods)' ctpl '{{.status.allocatable.cpu}}, {{.status.allocatable.memory}}, {{.status.allocatable.pods}}' node "${OPT_NODE}"
  tk_show 'Kubelet and runtime' ctpl '{{.status.nodeInfo.kubeletVersion}}, {{.status.nodeInfo.containerRuntimeVersion}}, {{.status.nodeInfo.osImage}}' node "${OPT_NODE}"
  tk_check 'Every pod on the node is ready' empty '' 15 'Pods on this node that are not ready.' 'get-pods diagnose-pod' ctpl "${TPL_not_ready_pods}" pods --all-namespaces "--field-selector=spec.nodeName=${OPT_NODE}"
  tk_wcheck 'No recent warning events about the node' empty '' 20 'Warnings that name this node.' 'get-node-conditions describe-node' last 10 ctpl "${TPL_warn_events}" events --all-namespaces "--field-selector=involvedObject.kind=Node,involvedObject.name=${OPT_NODE},type=Warning"
  tk_endreport
}

tk_run main
