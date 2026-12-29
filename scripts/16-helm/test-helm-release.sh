#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# test-helm-release.sh - Run the test hooks of a release (the pods in the chart's tests folder).
#
# Category  : 16-helm (Helm)
# Operation : CHANGE (modifies resources)
# Help      : ./test-helm-release.sh --help
#
# Generated from registry/16-helm.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='test-helm-release'
TK_PURPOSE='Run the test hooks of a release (the pods in the chart'\''s tests folder).'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  test-helm-release  (version 1.0.0, category 16-helm)

PURPOSE
  Run the test hooks of a release (the pods in the chart's tests folder).

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script runs a
  controlled experiment against the Helm releases and reports whether the
  result matches what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-helm-release.sh --release VALUE [OPTIONS]
  Windows       test-helm-release.bat --release VALUE [OPTIONS]
  PowerShell    .\test-helm-release.ps1 --release VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --release VALUE       Helm release name

OPTIONAL ARGUMENTS
  --logs                Print the logs of the test pods
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./test-helm-release.sh --namespace demo --release demo-release
    ./test-helm-release.sh --namespace demo --release demo-release --logs --timeout 3m
  Windows
    test-helm-release.bat --namespace demo --release demo-release
    test-helm-release.bat --namespace demo --release demo-release --logs --timeout 3m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm test <release> --namespace=<ns> --timeout=<timeout>s [--logs]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Helm tests are small pods that call the application and exit 0 on success.
  Each toolkit chart ships at least one.
  Test pods stay in the namespace afterwards so you can read their logs;
  they are removed by the next test run or by uninstall.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  create pods in the namespace (the test pods)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  get-helm-release-status, check-helm-errors, test-java-api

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
  docs/12-Helm-Command-Reference.md
  https://helm.sh/docs/
  https://helm.sh/docs/topics/charts/
  https://helm.sh/docs/chart_best_practices/
  https://helm.sh/docs/faq/troubleshooting/
============================================================
TK_HELP_EOF

tk_begin
tk_arg release value '' 'k8sname' 1 'Helm release name'
tk_arg logs flag '' '' 0 'Print the logs of the test pods'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a
  tk_note "Running the Helm tests of release '${OPT_RELEASE}' in namespace '$(tk_value 'NS')' (test pods are created in the cluster)."
  a=(test "${OPT_RELEASE}" "--namespace=$(tk_value 'NS')" "--timeout=${OPT_TIMEOUT}s")
  [ -n "${OPT_LOGS}" ] && a+=(--logs)
  tk_helm "${a[@]}"
}

tk_run main
