#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-node-errors.sh - Show unhealthy conditions and warning events of one node.
#
# Category  : 05-nodes (Node Management)
# Operation : read-only
# Help      : ./get-node-errors.sh --help
#
# Generated from registry/05-nodes.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-node-errors'
TK_PURPOSE='Show unhealthy conditions and warning events of one node.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-node-errors  (version 1.0.0, category 05-nodes)

PURPOSE
  Show unhealthy conditions and warning events of one node.

SIMPLE EXPLANATION
  Errors are the incident reports of the store: something went wrong and
  somebody wrote down what they saw. This script reads the current errors
  and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current errors.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-node-errors.sh --node VALUE [OPTIONS]
  Windows       get-node-errors.bat --node VALUE [OPTIONS]
  PowerShell    .\get-node-errors.ps1 --node VALUE [OPTIONS]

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
    ./get-node-errors.sh --node worker-1
    ./get-node-errors.sh --node worker-1 --output json
  Windows
    get-node-errors.bat --node worker-1
    get-node-errors.bat --node worker-1 --output json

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
  kubectl get events --all-namespaces
  --field-selector=involvedObject.kind=Node,involvedObject.name=<node>,type=Warning -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: sometimes required (depends on your cluster
  RBAC).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list node
  get, list events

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
  diagnose-node, get-node-events, get-node-conditions, get-not-ready-nodes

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
  https://kubernetes.io/docs/concepts/architecture/nodes/
  https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/
  https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/
============================================================
TK_HELP_EOF

tk_begin
tk_arg node value '' 'k8sname' 1 'Node name'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_ready <<'TK_BLOCK_EOF' || true
{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_ready="${TPL_ready%$'\n'}"

IFS= read -r -d '' TPL_bad_conditions <<'TK_BLOCK_EOF' || true
{{range .status.conditions}}{{if or (and (eq .type "Ready") (ne .status "True")) (and (ne .type "Ready") (eq .status "True"))}}{{.type}}={{.status}} ({{.reason}}): {{.message}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_bad_conditions="${TPL_bad_conditions%$'\n'}"

main() {
  tk_report 'Node errors'
  tk_field Node "${OPT_NODE}"
  tk_check 'The node exists' ok '' 6 'No node with this name.' get-nodes k get node "${OPT_NODE}" -o name
  tk_check 'The node is Ready' eq True 15 'The kubelet on this node is not reporting Ready. Pods on it may be unreachable.' 'diagnose-node get-node-conditions' ctpl "${TPL_ready}" node "${OPT_NODE}"
  tk_wcheck 'No unhealthy condition' empty '' 15 'Conditions other than Ready should be False; Ready should be True.' 'get-node-conditions get-node-pressure' ctpl "${TPL_bad_conditions}" node "${OPT_NODE}"
  tk_evidence 'Warning events for this node' ctpl '{{range .items}}{{.reason}}: {{.message}}{{"\n"}}{{end}}' events --all-namespaces "--field-selector=involvedObject.kind=Node,involvedObject.name=${OPT_NODE},type=Warning"
  tk_endreport
}

tk_run main
