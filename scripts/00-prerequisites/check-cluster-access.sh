#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-cluster-access.sh - Check that the cluster answers, who you are signed in as, and that basic reads work.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : read-only
# Help      : ./check-cluster-access.sh --help
#
# Generated from registry/00-prerequisites.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-cluster-access'
TK_PURPOSE='Check that the cluster answers, who you are signed in as, and that basic reads work.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-cluster-access  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check that the cluster answers, who you are signed in as, and that basic
  reads work.

SIMPLE EXPLANATION
  A cluster is like the whole grocery store: many departments working
  together under one roof. This script inspects the cluster parts and tells
  you PASS or FAIL for each thing it looked at. It only looks; it never
  fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-cluster-access.sh [OPTIONS]
  Windows       check-cluster-access.bat [OPTIONS]
  PowerShell    .\check-cluster-access.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./check-cluster-access.sh --namespace demo
    ./check-cluster-access.sh --namespace demo --output json
  Windows
    check-cluster-access.bat --namespace demo
    check-cluster-access.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz
  kubectl auth whoami -o jsonpath={.status.userInfo.username}
  kubectl auth can-i list namespaces
  kubectl auth can-i list pods

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on /readyz and /version
  create selfsubjectreviews and selfsubjectaccessreviews (allowed for every
  authenticated user by default)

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
  check-kubeconfig, check-required-permissions, get-cluster-status,
  check-cluster-connectivity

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
  docs/03-Tool-Installation.md
  https://kubernetes.io/docs/tasks/tools/
  https://helm.sh/docs/intro/install/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_lreport 'Cluster access check'
  tk_field Context "$(tk_value 'CTX')"
  tk_check 'The API server answers (/readyz)' ok '' 4 'The API server did not answer. The cluster may be stopped, the network path blocked, or the kubeconfig wrong.' 'check-kubeconfig check-cluster-connectivity' k get --raw=/readyz
  tk_show 'Server version' fn tk_k8s_server_version
  tk_show 'Signed in as' k auth whoami -o 'jsonpath={.status.userInfo.username}'
  tk_wcheck 'You may list namespaces' eq yes 5 'Your account cannot list namespaces. Namespaced scripts still work when you pass --namespace.' check-user-permission k auth can-i list namespaces
  tk_wcheck 'You may list pods in the selected namespace' eq yes 5 'Your account cannot list pods here.' check-user-permission kn auth can-i list pods
  tk_wcheck 'kubectl is within one minor version of the cluster' ok '' 8 'A larger difference is outside the Kubernetes version skew policy.' check-version-compatibility fn tk_k8s_skew
  tk_endreport
}

tk_run main
