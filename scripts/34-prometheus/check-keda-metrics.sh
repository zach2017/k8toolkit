#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-keda-metrics.sh - Check that KEDA's own metrics arrive in Prometheus and show scaler activity and errors.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : ./check-keda-metrics.sh --help
#
# Generated from registry/34-prometheus.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-keda-metrics'
TK_PURPOSE='Check that KEDA'\''s own metrics arrive in Prometheus and show scaler activity and errors.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-keda-metrics  (version 1.0.0, category 34-prometheus)

PURPOSE
  Check that KEDA's own metrics arrive in Prometheus and show scaler
  activity and errors.

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  inspects the Prometheus metrics and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keda-metrics.sh [OPTIONS]
  Windows       check-keda-metrics.bat [OPTIONS]
  PowerShell    .\check-keda-metrics.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself, for example http://localhost:9090
                        (default: through the API server)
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
    ./check-keda-metrics.sh
    ./check-keda-metrics.sh --output json
  Windows
    check-keda-metrics.bat
    check-keda-metrics.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  KEDA exposes these metrics on the operator pod (port 'metrics');
  config/values/keda.yaml switches them on and the toolkit's monitoring
  chart scrapes them.
  'No errors' is only meaningful when the first two checks passed.
  Prometheus is reached through the API server's service proxy
  (PROMETHEUS_SERVICE in your profile, by default prometheus-operated:9090
  in the monitoring namespace). Needs the permission 'get services/proxy'
  there, or --prometheus-url.
  The Bash version needs jq to read Prometheus answers; the PowerShell
  version needs nothing extra.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version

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
  get-keda-metrics, get-keda-status, check-keda-scaler,
  check-prometheus-targets, query-prometheus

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
  docs/27-Prometheus-Queries.md
  https://prometheus.io/docs/prometheus/latest/querying/basics/
  https://prometheus.io/docs/prometheus/latest/querying/api/
  https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack
  https://prometheus-operator.dev/docs/api-reference/api/
============================================================
TK_HELP_EOF

tk_begin
tk_arg prometheus-url value '' 'url' 0 'Address of Prometheus if you forward its port yourself, for example http://localhost:9090 (default: through the API server)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local _i _k _v
  tk_report 'KEDA metrics check'
  tk_check 'Prometheus answers' ok '' 15 'Prometheus did not answer.' get-prometheus-status fn tk_prom_ready
  tk_check 'KEDA is scraped (keda_build_info)' nonempty '' 6 'No KEDA metrics. KEDA'\''s metrics endpoint is not enabled, or no monitor scrapes the operator.' 'install-monitoring-config get-keda-status check-prometheus-targets' fn tk_prom_value 'count(keda_build_info)'
  tk_wcheck 'Scaler metrics exist (keda_scaler_active)' nonempty '' 20 'No scaler metrics. They appear once a ScaledObject exists and KEDA has polled its trigger.' get-scaled-objects fn tk_prom_value 'count(keda_scaler_active)'
  tk_evidence 'Active scalers (1 = above its activation threshold)' fn tk_prom keda_scaler_active
  tk_evidence 'Current trigger values' fn tk_prom keda_scaler_metrics_value
  tk_check 'No scaler reported errors in the last 10 minutes' empty '' 15 'KEDA could not read these triggers. The workloads behind them are scaled on a fallback value or not at all.' 'check-keda-scaler get-keda-logs' fn tk_prom 'sum by (scaledObject, scaler) (increase(keda_scaler_detail_errors_total[10m])) > 0'
  tk_wcheck 'No ScaledObject reported errors in the last 10 minutes' empty '' 20 'ScaledObjects with errors.' get-keda-errors fn tk_prom 'sum by (scaledObject) (increase(keda_scaled_object_errors_total[10m])) > 0'
  tk_endreport
}

tk_run main
