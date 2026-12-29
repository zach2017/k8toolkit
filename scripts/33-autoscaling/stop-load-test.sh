#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# stop-load-test.sh - Stop a running load test at once - delete the load test Job and tell a foreground traffic generator to end.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : CHANGE (modifies resources)
# Help      : ./stop-load-test.sh --help
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='stop-load-test'
TK_PURPOSE='Stop a running load test at once - delete the load test Job and tell a foreground traffic generator to end.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  stop-load-test  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Stop a running load test at once - delete the load test Job and tell a
  foreground traffic generator to end.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script stops an activity that
  this toolkit started.

WHEN TO USE
  - You want the load test to end now.

USAGE
  Linux/macOS   ./stop-load-test.sh [OPTIONS]
  Windows       stop-load-test.bat [OPTIONS]
  PowerShell    .\stop-load-test.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the Job [default: tk-load-test]
  --from-pod VALUE      Test pod in which generate-http-traffic may be
                        running [default: profile TEST_POD_NAME]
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
    ./stop-load-test.sh --namespace demo --dry-run
    ./stop-load-test.sh --namespace demo
  Windows
    stop-load-test.bat --namespace demo --dry-run
    stop-load-test.bat --namespace demo

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get job <name> -o go-template=<fields>
  kubectl get job <name> -o name
  kubectl delete job <name> --cascade=foreground --wait=false (adds --dry-run=server with --dry-run)
  kubectl get pod <from-pod> -o name
  kubectl exec <from-pod> -- touch /tmp/tk-stop-traffic

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Only Jobs that start-load-test created are deleted.
  No confirmation is asked: stopping load is always safe.
  The marker file only matters to generate-http-traffic, which removes it
  again when it starts.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list job
  delete job
  get, list pod
  create pods/exec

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
  start-load-test, verify-scale-down, watch-replica-count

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
  docs/26-KEDA-Autoscaling.md
  https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
  https://keda.sh/docs/latest/concepts/scaling-deployments/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value 'tk-load-test' 'k8sname' 0 'Name of the Job'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod in which generate-http-traffic may be running'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  OPT_ISLOAD="$(tk_get_try tpl '{{with .metadata.labels}}{{with index . "tk.toolkit/load-test"}}{{.}}{{end}}{{end}}' job "${OPT_NAME}")"
  if ! tk_ok kn get job "${OPT_NAME}" -o name; then
    tk_note "No load test Job named ${OPT_NAME} in namespace $(tk_value 'NS')."
  else
    if [ "${OPT_ISLOAD}" != true ]; then
      tk_fail 16 "Job ${OPT_NAME} was not started by start-load-test (it lacks the label tk.toolkit/load-test=true). Refusing to delete it."
    fi
    tk_mutate "Stop load test ${OPT_NAME} (delete the Job and its pods)" delete job "${OPT_NAME}" --cascade=foreground --wait=false
    if [ -z "${OPT_DRY_RUN}" ]; then
      tk_note 'Stopped. Autoscalers scale back down after their quiet period.'
    fi
  fi
  if tk_ok kn get pod "${OPT_FROM_POD}" -o name; then
    if [ -n "${OPT_DRY_RUN}" ]; then
      tk_note "PREVIEW ONLY: would leave the marker file /tmp/tk-stop-traffic in pod ${OPT_FROM_POD}, which ends a running generate-http-traffic."
    else
      tk_kn_try exec "${OPT_FROM_POD}" -- touch /tmp/tk-stop-traffic
      if [ "${TK_RC}" = 0 ]; then
        tk_note "Told any traffic generator in pod ${OPT_FROM_POD} to end; it stops within a second or two."
      else
        tk_warn "Could not reach pod ${OPT_FROM_POD}. A foreground traffic generator there ends by itself after its --duration."
      fi
    fi
  fi
}

tk_run main
