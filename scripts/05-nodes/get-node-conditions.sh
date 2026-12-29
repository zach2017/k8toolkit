#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-node-conditions.sh - Show every condition of one node with reason, message and last change.
#
# Category  : 05-nodes (Node Management)
# Operation : read-only
# Help      : ./get-node-conditions.sh --help
#
# Generated from registry/05-nodes.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-node-conditions'
TK_PURPOSE='Show every condition of one node with reason, message and last change.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-node-conditions  (version 1.0.0, category 05-nodes)

PURPOSE
  Show every condition of one node with reason, message and last change.

SIMPLE EXPLANATION
  A node is like one work area of the store with its own counters and power
  outlets; employees (pods) are placed on it. This script reads the current
  nodes and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current nodes.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-node-conditions.sh --node VALUE [OPTIONS]
  Windows       get-node-conditions.bat --node VALUE [OPTIONS]
  PowerShell    .\get-node-conditions.ps1 --node VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --node VALUE          Node name

OPTIONAL ARGUMENTS
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html (default: profile value, else table)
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
    ./get-node-conditions.sh --node worker-1
    ./get-node-conditions.sh --node worker-1 --output json
  Windows
    get-node-conditions.bat --node worker-1
    get-node-conditions.bat --node worker-1 --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get node <node> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: sometimes required (depends on your cluster
  RBAC).
  Healthy values: Ready=True; MemoryPressure, DiskPressure, PIDPressure and
  NetworkUnavailable=False.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  get-node-status, get-node-pressure, get-node-errors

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
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_conditions <<'TK_BLOCK_EOF' || true
{{range .status.conditions}}{{.type}}{{"\t"}}{{.status}}{{"\t"}}{{.reason}}{{"\t"}}{{.lastTransitionTime}}{{"\t"}}{{printf "%q" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_conditions="${TPL_conditions%$'\n'}"

main() {
  tk_table 'CONDITION,STATUS,REASON,LAST-TRANSITION:age,MESSAGE:unq' ctpl "${TPL_conditions}" node "${OPT_NODE}"
}

tk_run main
