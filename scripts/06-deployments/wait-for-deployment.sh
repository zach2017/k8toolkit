#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# wait-for-deployment.sh - Wait until a Deployment has finished rolling out, up to the time limit.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : read-only
# Help      : ./wait-for-deployment.sh --help
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='wait-for-deployment'
TK_PURPOSE='Wait until a Deployment has finished rolling out, up to the time limit.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  wait-for-deployment  (version 1.0.0, category 06-deployments)

PURPOSE
  Wait until a Deployment has finished rolling out, up to the time limit.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script waits, up to a time limit, until the deployments reach the state
  you asked for.

WHEN TO USE
  - A following step needs the deployment to be ready first.
  - In automation, between two steps.

USAGE
  Linux/macOS   ./wait-for-deployment.sh --name VALUE [OPTIONS]
  Windows       wait-for-deployment.bat --name VALUE [OPTIONS]
  PowerShell    .\wait-for-deployment.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./wait-for-deployment.sh --namespace demo --name grocery-api
  Windows
    wait-for-deployment.bat --namespace demo --name grocery-api

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl rollout status deployment/<name> --timeout=<timeout>s

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, watch deployment

COMMON ERRORS
  - Timeout (exit 7): the Deployment did not become ready in time.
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
  check-deployment-readiness, get-deployment-errors, wait-for-pod,
  diagnose-deployment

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
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Deployment name'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_note "Waiting up to ${OPT_TIMEOUT}s for deployment/${OPT_NAME} to roll out."
  tk_rollout_wait "deployment/${OPT_NAME}"
  tk_note 'Rollout complete.'
}

tk_run main
