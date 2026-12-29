# =============================================================================
# uninstall-prometheus.ps1 - Remove the Prometheus monitoring stack (its stored metrics are lost; the CRDs and your monitors stay).
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\uninstall-prometheus.ps1 --help   (or uninstall-prometheus.bat /?)
#
# Generated from registry/34-prometheus.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib\powershell) and run tools/generate.py again.
# =============================================================================
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', '..', 'lib', 'powershell', 'Tk.ps1'))

$TkHelp = @'
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  uninstall-prometheus  (version 1.0.0, category 34-prometheus)

PURPOSE
  Remove the Prometheus monitoring stack (its stored metrics are lost; the
  CRDs and your monitors stay).

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  removes the Prometheus metrics from the cluster after asking for
  confirmation.

WHEN TO USE
  - The component is no longer needed.
  - You are cleaning up a demonstration.

USAGE
  Linux/macOS   ./uninstall-prometheus.sh [OPTIONS]
  Windows       uninstall-prometheus.bat [OPTIONS]
  PowerShell    .\uninstall-prometheus.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./uninstall-prometheus.sh --dry-run
    ./uninstall-prometheus.sh --yes
  Windows
    uninstall-prometheus.bat --dry-run
    uninstall-prometheus.bat --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm uninstall <release> --namespace <monitoring_namespace> --wait

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: Monitoring, alerting and all dashboards stop. Collected
  metrics are deleted with the pods unless you configured persistent
  storage..
  Administrator permissions: required (cluster-admin or equivalent).
  KEDA ScaledObjects with a prometheus trigger can no longer read their
  metric: they switch to their fallback replica count (or stay at their last
  size).
  To remove the CRDs as well - which deletes EVERY ServiceMonitor,
  PodMonitor and rule in the cluster - use delete-crd on purpose, one by
  one.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  delete on everything the release created; delete secrets (Helm release
  records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-prometheus, uninstall-monitoring-config, get-scaled-objects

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
'@
Initialize-Tk @{ Name = 'uninstall-prometheus'; Purpose = 'Remove the Prometheus monitoring stack (its stored metrics are lost; the CRDs and your monitors stay).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkHelmUninstall @("$(Get-TkVal 'VER.prometheus.release')", "$(Get-TkVal 'CFG.MONITORING_NAMESPACE')")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('The CRDs of the Prometheus Operator (ServiceMonitor, PodMonitor, PrometheusRule ...) are kept, as Helm never deletes CRDs. Your monitors and rules stay as inert objects.')
        Invoke-TkNote @('Secret grafana-admin and any PersistentVolumeClaims are not removed.')
    }
}

Start-Tk { Invoke-Main }
