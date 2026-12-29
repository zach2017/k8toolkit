#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# resume-cronjob.sh - Let a suspended CronJob start runs again on its schedule.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : CHANGE (modifies resources)
# Help      : ./resume-cronjob.sh --help
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='resume-cronjob'
TK_PURPOSE='Let a suspended CronJob start runs again on its schedule.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  resume-cronjob  (version 1.0.0, category 06-deployments)

PURPOSE
  Let a suspended CronJob start runs again on its schedule.

SIMPLE EXPLANATION
  Workloads are the different kinds of staffing plans in the store:
  permanent counters, one-off tasks and scheduled chores. This script lets
  paused workloads continue.

WHEN TO USE
  - Your edits are done.

USAGE
  Linux/macOS   ./resume-cronjob.sh --name VALUE [OPTIONS]
  Windows       resume-cronjob.bat --name VALUE [OPTIONS]
  PowerShell    .\resume-cronjob.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          CronJob name

OPTIONAL ARGUMENTS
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
    ./resume-cronjob.sh --namespace demo --name grocery-api
    ./resume-cronjob.sh --namespace demo --name grocery-api --dry-run
  Windows
    resume-cronjob.bat --namespace demo --name grocery-api
    resume-cronjob.bat --namespace demo --name grocery-api --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl patch cronjob <name> --type=merge --patch-file=<tmp>/resume.json (adds --dry-run=server
  with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  patch cronjob

COMMON ERRORS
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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  suspend-cronjob, get-cronjobs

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
tk_arg name value '' 'k8sname' 1 'CronJob name'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_suspend_false <<'TK_BLOCK_EOF' || true
{"spec":{"suspend":false}}
TK_BLOCK_EOF
TPL_suspend_false="${TPL_suspend_false%$'\n'}"

main() {
  tk_render_to "$(tk_value 'TMP')/resume.json" "${TPL_suspend_false}"
  tk_mutate "Resume cronjob/${OPT_NAME}" patch cronjob "${OPT_NAME}" --type=merge "--patch-file=$(tk_value 'TMP')/resume.json"
  tk_note 'Runs that were missed while suspended are not caught up, unless startingDeadlineSeconds allows it.'
}

tk_run main
