#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# watch-cluster-health.sh - Refresh a list of nodes and of pods that are not healthy until Ctrl+C or the time limit.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : ./watch-cluster-health.sh --help
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='watch-cluster-health'
TK_PURPOSE='Refresh a list of nodes and of pods that are not healthy until Ctrl+C or the time limit.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  watch-cluster-health  (version 1.0.0, category 02-cluster)

PURPOSE
  Refresh a list of nodes and of pods that are not healthy until Ctrl+C or
  the time limit.

SIMPLE EXPLANATION
  A cluster is like the whole grocery store: many departments working
  together under one roof. This script refreshes the view of the cluster
  parts every few seconds until you stop it or the time limit ends.

WHEN TO USE
  - You are waiting for a change to finish.
  - You want to see behaviour over time.

USAGE
  Linux/macOS   ./watch-cluster-health.sh [OPTIONS]
  Windows       watch-cluster-health.bat [OPTIONS]
  PowerShell    .\watch-cluster-health.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text (default: profile value,
                        else table)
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
    ./watch-cluster-health.sh --interval 5 --timeout 10m
  Windows
    watch-cluster-health.bat --interval 5 --timeout 10m

EXPECTED OUTPUT
  Every few seconds: the pods in the cluster that are not healthy. 'No
  resources found' means everything is healthy.

WHAT IT RUNS
  kubectl get pods -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Stops after --timeout so it can never run forever.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  get-cluster-health, watch-nodes, watch-pods, get-unhealthy-pods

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
tk_arg interval value '5' 'posint' 0 'Seconds between refreshes'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,text' 0 'Output format: table, text (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_unhealthy <<'TK_BLOCK_EOF' || true
{{range .items}}{{$bad := false}}{{if and (ne .status.phase "Running") (ne .status.phase "Succeeded")}}{{$bad = true}}{{end}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$bad = true}}{{end}}{{end}}{{end}}{{if $bad}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{.status.phase}}{{"\t"}}{{range .status.containerStatuses}}{{.ready}},{{end}}{{"\t"}}{{range .status.containerStatuses}}{{.restartCount}},{{end}}{{"\t"}}{{.spec.nodeName}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_unhealthy="${TPL_unhealthy%$'\n'}"

main() {
  OPT_WATCH=true
  OPT_ALL_NAMESPACES=true
  tk_list 'NAMESPACE,POD,PHASE,READY:ratio,RESTARTS:sum,NODE,AGE:age' "${TPL_unhealthy}" pods
}

tk_run main
