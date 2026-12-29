#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-cluster-permissions.sh - Check which cluster-wide reads your account may perform.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : ./check-cluster-permissions.sh --help
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-cluster-permissions'
TK_PURPOSE='Check which cluster-wide reads your account may perform.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-cluster-permissions  (version 1.0.0, category 02-cluster)

PURPOSE
  Check which cluster-wide reads your account may perform.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script inspects the
  permission rules and tells you PASS or FAIL for each thing it looked at.
  It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-cluster-permissions.sh [OPTIONS]
  Windows       check-cluster-permissions.bat [OPTIONS]
  PowerShell    .\check-cluster-permissions.ps1 [OPTIONS]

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
    ./check-cluster-permissions.sh
    ./check-cluster-permissions.sh --output json
  Windows
    check-cluster-permissions.bat
    check-cluster-permissions.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl auth whoami -o jsonpath={.status.userInfo.username}
  kubectl auth whoami -o jsonpath={.status.userInfo.groups}
  kubectl auth can-i list nodes
  kubectl auth can-i list namespaces
  kubectl auth can-i list pods --all-namespaces
  kubectl auth can-i list events --all-namespaces
  kubectl auth can-i list customresourcedefinitions.apiextensions.k8s.io
  kubectl auth can-i list persistentvolumes
  kubectl auth can-i get nodes.metrics.k8s.io
  kubectl auth can-i create clusterrolebindings.rbac.authorization.k8s.io

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  create selfsubjectaccessreviews / selfsubjectrulesreviews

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
  check-required-permissions, check-user-permission,
  get-effective-permissions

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

main() {
  tk_report 'Cluster-wide permissions'
  tk_show 'Signed in as' k auth whoami -o 'jsonpath={.status.userInfo.username}'
  tk_show Groups k auth whoami -o 'jsonpath={.status.userInfo.groups}'
  tk_wcheck 'list nodes' eq yes 5 'Node and capacity scripts will report UNKNOWN.' check-user-permission k auth can-i list nodes
  tk_wcheck 'list namespaces' eq yes 5 'Pass --namespace explicitly to namespaced scripts.' check-user-permission k auth can-i list namespaces
  tk_wcheck 'list pods in all namespaces' eq yes 5 '--all-namespaces will be refused.' check-user-permission k auth can-i list pods --all-namespaces
  tk_wcheck 'list events in all namespaces' eq yes 5 'Cluster-wide event scripts will be refused.' check-user-permission k auth can-i list events --all-namespaces
  tk_wcheck 'list customresourcedefinitions' eq yes 5 'Component detection (Istio, KEDA) will be limited.' check-user-permission k auth can-i list customresourcedefinitions.apiextensions.k8s.io
  tk_wcheck 'list persistentvolumes' eq yes 5 'Storage overview scripts will report UNKNOWN.' check-user-permission k auth can-i list persistentvolumes
  tk_wcheck 'read node metrics' eq yes 5 'kubectl top nodes will be refused.' check-user-permission k auth can-i get nodes.metrics.k8s.io
  tk_wcheck 'Not an RBAC administrator (least privilege)' eq no 5 'Your account may create ClusterRoleBindings, which means it can grant itself anything. Use a less privileged account for everyday reads.' 'create-role create-role-binding' k auth can-i create clusterrolebindings.rbac.authorization.k8s.io
  tk_endreport
}

tk_run main
