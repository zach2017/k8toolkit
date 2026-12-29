#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# rollback-helm-release.sh - Return a release to its previous revision (or to a chosen one).
#
# Category  : 16-helm (Helm)
# Operation : CHANGE (modifies resources)
# Help      : ./rollback-helm-release.sh --help
#
# Generated from registry/16-helm.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='rollback-helm-release'
TK_PURPOSE='Return a release to its previous revision (or to a chosen one).'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  rollback-helm-release  (version 1.0.0, category 16-helm)

PURPOSE
  Return a release to its previous revision (or to a chosen one).

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script goes back to
  an earlier version of the Helm releases.

WHEN TO USE
  - A new version misbehaves.

USAGE
  Linux/macOS   ./rollback-helm-release.sh --release VALUE [OPTIONS]
  Windows       rollback-helm-release.bat --release VALUE [OPTIONS]
  PowerShell    .\rollback-helm-release.ps1 --release VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --release VALUE       Helm release name

OPTIONAL ARGUMENTS
  --to-revision VALUE   Revision to return to (default: the previous one)
  --no-wait             Return right away instead of waiting for readiness
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./rollback-helm-release.sh --namespace demo --release demo-release --dry-run
    ./rollback-helm-release.sh --namespace demo --release demo-release --to-revision 2 --yes
  Windows
    rollback-helm-release.bat --namespace demo --release demo-release --dry-run
    rollback-helm-release.bat --namespace demo --release demo-release --to-revision 2 --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<ns>
  helm rollback <release> [<to-revision>] --namespace=<ns> --dry-run
  helm rollback <release> [<to-revision>] --namespace=<ns> --dry-run=server
  helm rollback <release> [<to-revision>] --namespace=<ns> [--wait] --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  A rollback restores the Kubernetes objects of the earlier revision. It
  does not restore data: database contents, realm changes and deleted
  volumes stay as they are.
  CRDs are not rolled back.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list secrets (Helm release records)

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-helm-release-history, upgrade-helm-chart, rollback-deployment,
  check-helm-errors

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
tk_arg to-revision value '' 'posint' 0 'Revision to return to (default: the previous one)'
tk_arg no-wait flag '' '' 0 'Return right away instead of waiting for readiness'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a
  if ! tk_ok h status "${OPT_RELEASE}" "--namespace=$(tk_value 'NS')"; then
    tk_fail 6 "Release '${OPT_RELEASE}' is not installed in namespace '$(tk_value 'NS')'."
  fi
  tk_banner "Roll back Helm release '${OPT_RELEASE}'"
  tk_confirm "Roll back release '${OPT_RELEASE}' in namespace '$(tk_value 'NS')'?"
  if [ -n "${OPT_DRY_RUN}" ]; then
    OPT_HMAJOR="$(tk_get fn tk_helm_major)" || exit $?
    if [ "${OPT_HMAJOR}" = 3 ]; then
      a=(rollback "${OPT_RELEASE}")
      [ -n "${OPT_TO_REVISION}" ] && a+=("${OPT_TO_REVISION}")
      a+=("--namespace=$(tk_value 'NS')")
      a+=(--dry-run)
      tk_helm "${a[@]}"
    else
      a=(rollback "${OPT_RELEASE}")
      [ -n "${OPT_TO_REVISION}" ] && a+=("${OPT_TO_REVISION}")
      a+=("--namespace=$(tk_value 'NS')")
      a+=(--dry-run=server)
      tk_helm "${a[@]}"
    fi
    tk_note 'DRY RUN: nothing was changed.'
  else
    a=(rollback "${OPT_RELEASE}")
    [ -n "${OPT_TO_REVISION}" ] && a+=("${OPT_TO_REVISION}")
    a+=("--namespace=$(tk_value 'NS')")
    [ -z "${OPT_NO_WAIT}" ] && a+=(--wait)
    a+=("--timeout=${OPT_TIMEOUT}s")
    tk_helm "${a[@]}"
    tk_note 'Done. A rollback is recorded as a NEW revision in the history.'
  fi
}

tk_run main
