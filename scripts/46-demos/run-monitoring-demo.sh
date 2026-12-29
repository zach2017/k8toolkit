#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# run-monitoring-demo.sh - Install Prometheus and Grafana with the demonstration dashboards and alerts (or reuse an existing Prometheus).
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : ./run-monitoring-demo.sh --help
#
# Generated from registry/46-demos.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='run-monitoring-demo'
TK_PURPOSE='Install Prometheus and Grafana with the demonstration dashboards and alerts (or reuse an existing Prometheus).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  run-monitoring-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Install Prometheus and Grafana with the demonstration dashboards and
  alerts (or reuse an existing Prometheus).

SIMPLE EXPLANATION
  Monitoring is the dashboard of a car: speed, fuel, warning lights.
  Prometheus collects the numbers every few seconds, Grafana draws the
  dials. Without it you only notice a problem when the car stops.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-monitoring-demo.sh [OPTIONS]
  Windows       run-monitoring-demo.bat [OPTIONS]
  PowerShell    .\run-monitoring-demo.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --start-at VALUE      Begin at this step id
  --stop-after VALUE    Stop after this step id
  --skip VALUE          Comma-separated step ids to skip
  --resume              Skip steps that already completed
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./run-monitoring-demo.sh --profile kind --dry-run
    ./run-monitoring-demo.sh --profile kind
  Windows
    run-monitoring-demo.bat --profile kind --dry-run
    run-monitoring-demo.bat --profile kind

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition prometheuses.monitoring.coreos.com -o name
  step prometheus: install-prometheus
  step config: install-monitoring-config
  step targets: get-prometheus-targets

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  Components that are already installed are reused and not recorded as part
  of the demonstration; cleanup-demo will not remove them.
  --dry-run passes through every step: nothing is changed.
  Missing metrics are not proof of health: check-java-metrics and
  get-prometheus-targets show whether data really arrives.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition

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
  run-complete-demo, install-prometheus, install-monitoring-config,
  get-prometheus-targets, port-forward-grafana, check-java-metrics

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
  docs/45-Hands-On-Labs.md
  https://kubernetes.io/docs/concepts/overview/
  https://istio.io/latest/docs/setup/getting-started/
  https://www.keycloak.org/getting-started/getting-started-kube
============================================================
TK_HELP_EOF

tk_begin
tk_arg start-at value '' 'name' 0 'Begin at this step id'
tk_arg stop-after value '' 'name' 0 'Stop after this step id'
tk_arg skip value '' 'str' 0 'Comma-separated step ids to skip'
tk_arg resume flag '' '' 0 'Skip steps that already completed'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_steps_begin monitoring
  if tk_ok k get customresourcedefinition prometheuses.monitoring.coreos.com -o name; then
    tk_note 'A Prometheus operator is already in the cluster: it is reused.'
  else
    tk_step prometheus 'Install Prometheus and Grafana (kube-prometheus-stack)' install-prometheus
  fi
  tk_step config 'Install dashboards, scrape rules and alerts of the demonstration' install-monitoring-config
  tk_step targets 'Check what Prometheus scrapes' get-prometheus-targets
  tk_steps_end
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Open Grafana: port-forward-grafana (the administrator password is in a Secret; get-grafana-status tells you where). Dashboards are never exposed publicly by the toolkit.'
    tk_note 'Useful queries: docs/prometheus/Prometheus-Queries-and-Troubleshooting.md'
  fi
}

tk_run main
