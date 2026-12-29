#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# delete-test-pod.sh - Delete the toolkit's diagnostic test pods (one by name, or all of them in the namespace).
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : ./delete-test-pod.sh --help
#
# Generated from registry/11-networking.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='delete-test-pod'
TK_PURPOSE='Delete the toolkit'\''s diagnostic test pods (one by name, or all of them in the namespace).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  delete-test-pod  (version 1.0.0, category 11-networking)

PURPOSE
  Delete the toolkit's diagnostic test pods (one by name, or all of them in
  the namespace).

SIMPLE EXPLANATION
  Networking is like the aisles, doors and phone lines of the store: the
  paths people and messages travel. This script removes network paths after
  asking for confirmation.

WHEN TO USE
  - The network path is no longer needed.

USAGE
  Linux/macOS   ./delete-test-pod.sh [OPTIONS]
  Windows       delete-test-pod.bat [OPTIONS]
  PowerShell    .\delete-test-pod.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Only this test pod (default: every toolkit test pod
                        in the namespace)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./delete-test-pod.sh --namespace demo --dry-run
    ./delete-test-pod.sh --namespace demo --yes
    ./delete-test-pod.sh --namespace demo --name tk-curl-test --yes
  Windows
    delete-test-pod.bat --namespace demo --dry-run
    delete-test-pod.bat --namespace demo --yes
    delete-test-pod.bat --namespace demo --name tk-curl-test --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get pod <name> -o go-template=<fields>
  kubectl delete pod <name> --wait=false (adds --dry-run=server with --dry-run)
  kubectl delete pods --selector=tk.toolkit/test-pod=true --wait=false (adds --dry-run=server with
  --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Only pods that carry the label tk.toolkit/test-pod=true are deleted. Your
  application pods are never touched.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pod
  delete pod
  delete pods

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  deploy-curl-test-pod, deploy-network-test-pod, cleanup-demo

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
  https://kubernetes.io/docs/concepts/services-networking/
  https://kubernetes.io/docs/concepts/services-networking/network-policies/
  https://gateway-api.sigs.k8s.io/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 0 'Only this test pod (default: every toolkit test pod in the namespace)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  if [ -n "${OPT_NAME}" ]; then
    OPT_MARK="$(tk_get_try tpl '{{with .metadata.labels}}{{index . "tk.toolkit/test-pod"}}{{end}}' pod "${OPT_NAME}")"
    if [ "${OPT_MARK}" != true ]; then
      tk_fail 16 "Pod '${OPT_NAME}' is not a toolkit test pod (label tk.toolkit/test-pod=true is missing), so this script will not delete it. Use delete-pod for other pods."
    fi
    tk_destroy "Delete test pod ${OPT_NAME}" delete pod "${OPT_NAME}" --wait=false
  else
    tk_destroy 'Delete every toolkit test pod (label tk.toolkit/test-pod=true)' delete pods --selector=tk.toolkit/test-pod=true --wait=false
  fi
}

tk_run main
