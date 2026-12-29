#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-etcd-status.sh - Check etcd health through the API server, and directly only where the platform allows it.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : ./check-etcd-status.sh --help
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-etcd-status'
TK_PURPOSE='Check etcd health through the API server, and directly only where the platform allows it.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-etcd-status  (version 1.0.0, category 02-cluster)

PURPOSE
  Check etcd health through the API server, and directly only where the
  platform allows it.

SIMPLE EXPLANATION
  The control plane is like the store manager's office: it decides who works
  where and keeps the official records. This script inspects the control
  plane parts and tells you PASS or FAIL for each thing it looked at. It
  only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-etcd-status.sh [OPTIONS]
  Windows       check-etcd-status.bat [OPTIONS]
  PowerShell    .\check-etcd-status.ps1 [OPTIONS]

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
    ./check-etcd-status.sh
    ./check-etcd-status.sh --output json
  Windows
    check-etcd-status.bat
    check-etcd-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz/etcd
  kubectl get --raw=/readyz/etcd-readiness
  kubectl get pods --namespace=kube-system --selector=component=etcd -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  This toolkit never connects to etcd directly and never reads its data.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get on the non-resource URL /readyz/etcd
  get on the non-resource URL /readyz/etcd-readiness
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
  get-control-plane-status, check-api-server, backup-namespace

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
  tk_report 'etcd check'
  tk_field Platform "$(tk_value 'CFG.PLATFORM')"
  tk_wcheck 'The API server can reach etcd (/readyz/etcd)' ok '' 15 'The API server reports a problem talking to etcd. On managed platforms contact the provider.' 'get-control-plane-status check-api-server' k get --raw=/readyz/etcd
  tk_wcheck 'etcd readiness for reads (/readyz/etcd-readiness)' ok '' 15 'The etcd readiness check failed or is not exposed on this platform.' check-api-server k get --raw=/readyz/etcd-readiness
  OPT_CP="$(tk_get_try ctpl "${TPL_cp_pods}" pods --namespace=kube-system --selector=component=etcd)"
  if [ -n "${OPT_CP}" ]; then
    tk_evidence 'etcd pods' ctpl "${TPL_cp_pods}" pods --namespace=kube-system --selector=component=etcd
  else
    tk_skip 'etcd pods' 'not visible: on AKS and other managed services the provider runs etcd and does not expose it. This is expected, not a failure'
  fi
  tk_endreport
}

tk_run main
