#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-scheduler.sh - Check that a scheduler is active by looking at its leader lease and at unscheduled pods.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : ./check-scheduler.sh --help
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-scheduler'
TK_PURPOSE='Check that a scheduler is active by looking at its leader lease and at unscheduled pods.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-scheduler  (version 1.0.0, category 02-cluster)

PURPOSE
  Check that a scheduler is active by looking at its leader lease and at
  unscheduled pods.

SIMPLE EXPLANATION
  The control plane is like the store manager's office: it decides who works
  where and keeps the official records. This script inspects the control
  plane parts and tells you PASS or FAIL for each thing it looked at. It
  only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-scheduler.sh [OPTIONS]
  Windows       check-scheduler.bat [OPTIONS]
  PowerShell    .\check-scheduler.ps1 [OPTIONS]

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
    ./check-scheduler.sh
    ./check-scheduler.sh --output json
  Windows
    check-scheduler.bat
    check-scheduler.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get lease kube-scheduler --namespace=kube-system -o jsonpath={.spec.holderIdentity}
  kubectl get lease kube-scheduler --namespace=kube-system -o jsonpath={.spec.renewTime}
  kubectl get pods --namespace=kube-system --selector=component=kube-scheduler -o
  go-template=<fields>
  kubectl get pods --all-namespaces --field-selector=status.phase=Pending -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list lease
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
  get-control-plane-status, get-pending-pods, check-controller-manager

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

IFS= read -r -d '' TPL_cp_pods <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}} {{.status.phase}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_cp_pods="${TPL_cp_pods%$'\n'}"

main() {
  tk_report 'Scheduler check'
  tk_field Platform "$(tk_value 'CFG.PLATFORM')"
  tk_wcheck 'The scheduler holds its leader lease' nonempty '' 15 'No kube-scheduler lease was found in kube-system. Some platforms keep it elsewhere; then this is not a failure.' get-control-plane-status k get lease kube-scheduler --namespace=kube-system -o 'jsonpath={.spec.holderIdentity}'
  tk_show 'Lease last renewed' k get lease kube-scheduler --namespace=kube-system -o 'jsonpath={.spec.renewTime}'
  OPT_CP="$(tk_get_try ctpl "${TPL_cp_pods}" pods --namespace=kube-system --selector=component=kube-scheduler)"
  if [ -n "${OPT_CP}" ]; then
    tk_evidence 'Scheduler pods' ctpl "${TPL_cp_pods}" pods --namespace=kube-system --selector=component=kube-scheduler
  else
    tk_skip 'Scheduler pod' 'not visible: managed by the platform or running outside the cluster'
  fi
  tk_wcheck 'No pod has been unscheduled for long' empty '' 15 'Pods without a node. A stopped scheduler is one possible cause; lack of capacity or taints is more common.' 'get-pending-pods diagnose-pending-pod' ctpl '{{range .items}}{{if not .spec.nodeName}}{{.metadata.namespace}}/{{.metadata.name}}{{"\n"}}{{end}}{{end}}' pods --all-namespaces --field-selector=status.phase=Pending
  tk_endreport
}

tk_run main
