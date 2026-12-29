#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-helm-release-status.sh - Show the status, revision, last deployment time and notes of one release.
#
# Category  : 16-helm (Helm)
# Operation : read-only
# Help      : ./get-helm-release-status.sh --help
#
# Generated from registry/16-helm.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-helm-release-status'
TK_PURPOSE='Show the status, revision, last deployment time and notes of one release.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-helm-release-status  (version 1.0.0, category 16-helm)

PURPOSE
  Show the status, revision, last deployment time and notes of one release.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script reads the
  current Helm releases and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current Helm releases.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-helm-release-status.sh --release VALUE [OPTIONS]
  Windows       get-helm-release-status.bat --release VALUE [OPTIONS]
  PowerShell    .\get-helm-release-status.ps1 --release VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --release VALUE       Helm release name

OPTIONAL ARGUMENTS
  --show-resources      Also list the Kubernetes objects of the release
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./get-helm-release-status.sh --namespace demo --release demo-release
    ./get-helm-release-status.sh --namespace keycloak --release keycloak --show-resources
  Windows
    get-helm-release-status.bat --namespace demo --release demo-release
    get-helm-release-status.bat --namespace keycloak --release keycloak --show-resources

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm status <release> --namespace=<ns>
  helm get manifest <release> --namespace=<ns>
  kubectl get -f <tmp>/release-manifest.yaml

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get secrets in the namespace (Helm release records)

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
  get-helm-release-history, get-helm-release-values, check-helm-errors,
  list-helm-releases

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
tk_arg show-resources flag '' '' 0 'Also list the Kubernetes objects of the release'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_print h status "${OPT_RELEASE}" "--namespace=$(tk_value 'NS')"
  if [ -n "${OPT_SHOW_RESOURCES}" ]; then
    tk_note ''
    tk_note 'Objects of the release (live state):'
    tk_write_to "$(tk_value 'TMP')/release-manifest.yaml" h get manifest "${OPT_RELEASE}" "--namespace=$(tk_value 'NS')"
    tk_kn get -f "$(tk_value 'TMP')/release-manifest.yaml"
  fi
}

tk_run main
