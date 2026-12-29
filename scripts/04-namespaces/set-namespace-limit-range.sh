#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# set-namespace-limit-range.sh - Create or update a LimitRange that gives containers default CPU and memory requests and limits.
#
# Category  : 04-namespaces (Namespace Management)
# Operation : CHANGE (modifies resources)
# Help      : ./set-namespace-limit-range.sh --help
#
# Generated from registry/04-namespaces.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='set-namespace-limit-range'
TK_PURPOSE='Create or update a LimitRange that gives containers default CPU and memory requests and limits.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  set-namespace-limit-range  (version 1.0.0, category 04-namespaces)

PURPOSE
  Create or update a LimitRange that gives containers default CPU and memory
  requests and limits.

SIMPLE EXPLANATION
  A namespace is like one department of the store (bakery, dairy): the same
  building, but its own shelves and its own staff list. This script sets a
  value on the namespaces.

WHEN TO USE
  - A limit or default must be defined.

USAGE
  Linux/macOS   ./set-namespace-limit-range.sh [OPTIONS]
  Windows       set-namespace-limit-range.bat [OPTIONS]
  PowerShell    .\set-namespace-limit-range.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the LimitRange [default: toolkit-limits]
  --default-request-cpu VALUE
                        Default CPU request [default: 100m]
  --default-request-memory VALUE
                        Default memory request [default: 128Mi]
  --default-limit-cpu VALUE
                        Default CPU limit [default: 500m]
  --default-limit-memory VALUE
                        Default memory limit [default: 512Mi]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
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
    ./set-namespace-limit-range.sh --namespace demo
    ./set-namespace-limit-range.sh --namespace demo --default-limit-memory 1Gi --dry-run
  Windows
    set-namespace-limit-range.bat --namespace demo
    set-namespace-limit-range.bat --namespace demo --default-limit-memory 1Gi --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: LimitRange>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Defaults apply to pods created afterwards. Running pods keep what they
  have.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch limitrange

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-cluster-limit-ranges, set-namespace-quota, get-pods-without-limits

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
  https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/
  https://kubernetes.io/docs/concepts/policy/resource-quotas/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value 'toolkit-limits' 'k8sname' 0 'Name of the LimitRange'
tk_arg default-request-cpu value '100m' 'quantity' 0 'Default CPU request'
tk_arg default-request-memory value '128Mi' 'quantity' 0 'Default memory request'
tk_arg default-limit-cpu value '500m' 'quantity' 0 'Default CPU limit'
tk_arg default-limit-memory value '512Mi' 'quantity' 0 'Default memory limit'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_limitrange_manifest <<'TK_BLOCK_EOF' || true
apiVersion: v1
kind: LimitRange
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  limits:
    - type: Container
      defaultRequest:
        cpu: %{default-request-cpu|q}
        memory: %{default-request-memory|q}
      default:
        cpu: %{default-limit-cpu|q}
        memory: %{default-limit-memory|q}
TK_BLOCK_EOF
TPL_limitrange_manifest="${TPL_limitrange_manifest%$'\n'}"

main() {
  tk_explicit namespace
  tk_apply "${TPL_limitrange_manifest}"
}

tk_run main
