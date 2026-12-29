#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-node-network.sh - Check the network-related state of one node (addresses, pod range, NetworkUnavailable condition).
#
# Category  : 05-nodes (Node Management)
# Operation : read-only
# Help      : ./check-node-network.sh --help
#
# Generated from registry/05-nodes.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-node-network'
TK_PURPOSE='Check the network-related state of one node (addresses, pod range, NetworkUnavailable condition).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-node-network  (version 1.0.0, category 05-nodes)

PURPOSE
  Check the network-related state of one node (addresses, pod range,
  NetworkUnavailable condition).

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script inspects the network paths
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-node-network.sh --node VALUE [OPTIONS]
  Windows       check-node-network.bat --node VALUE [OPTIONS]
  PowerShell    .\check-node-network.ps1 --node VALUE [OPTIONS]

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
    ./check-node-network.sh --node worker-1
    ./check-node-network.sh --node worker-1 --output json
  Windows
    check-node-network.bat --node worker-1
    check-node-network.bat --node worker-1 --output json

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
  get-cluster-network-info, check-pod-connectivity, diagnose-node,
  diagnose-network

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

main() {
  tk_report 'Node network check'
  tk_field Node "${OPT_NODE}"
  tk_check 'The node exists' ok '' 6 'No node with this name.' get-nodes k get node "${OPT_NODE}" -o name
  tk_check 'The node is Ready' eq True 15 'A node that is not Ready often has a network or kubelet problem.' diagnose-node ctpl "${TPL_ready}" node "${OPT_NODE}"
  tk_show Addresses ctpl '{{range .status.addresses}}{{.type}}={{.address}} {{end}}' node "${OPT_NODE}"
  tk_check 'The node has an internal IP address' nonempty '' 15 'Without an InternalIP the control plane cannot reach the kubelet.' describe-node ctpl '{{range .status.addresses}}{{if eq .type "InternalIP"}}{{.address}}{{end}}{{end}}' node "${OPT_NODE}"
  tk_show 'Pod address range' ctpl '{{or .spec.podCIDR "(not set on the Node object; normal for several network plugins)"}}' node "${OPT_NODE}"
  tk_wcheck 'NetworkUnavailable is not True' ne True 15 'The network plugin has not configured this node.' 'get-cluster-network-info get-pod-logs' ctpl '{{range .status.conditions}}{{if eq .type "NetworkUnavailable"}}{{.status}}{{end}}{{end}}' node "${OPT_NODE}"
  tk_endreport
}

tk_run main
