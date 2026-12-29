# =============================================================================
# install-monitoring-config.ps1 - Install the toolkit's monitoring rules - scrape configuration for Istio, Java, KEDA and Keycloak, alert rules and Grafana dashboards.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : CHANGE (modifies resources)
# Help      : .\install-monitoring-config.ps1 --help   (or install-monitoring-config.bat /?)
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
  install-monitoring-config  (version 1.0.0, category 34-prometheus)

PURPOSE
  Install the toolkit's monitoring rules - scrape configuration for Istio,
  Java, KEDA and Keycloak, alert rules and Grafana dashboards.

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  installs the pinned version of the Prometheus metrics with Helm and waits
  until it is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-monitoring-config.sh [OPTIONS]
  Windows       install-monitoring-config.bat [OPTIONS]
  PowerShell    .\install-monitoring-config.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --release VALUE       Helm release name [default: monitoring-config]
  --namespace VALUE     Namespace of the component (default: profile value
                        MONITORING_NAMESPACE)
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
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
    ./install-monitoring-config.sh --dry-run
    ./install-monitoring-config.sh
    ./install-monitoring-config.sh --profile kind
  Windows
    install-monitoring-config.bat --dry-run
    install-monitoring-config.bat
    install-monitoring-config.bat --profile kind

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition podmonitors.monitoring.coreos.com -o name
  helm upgrade --install <release> <root>/helm/monitoring --namespace <ns> [--version ] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  What it installs is described in helm/monitoring/README.md: a PodMonitor
  for every sidecar (which also carries the application metrics), monitors
  for istiod and KEDA, 13 alert rules and five dashboards.
  Alert rules include 'metrics are missing' alerts, so a broken scrape is
  noticed instead of looking like a quiet system.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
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
  install-prometheus, get-prometheus-targets, get-prometheus-rules,
  check-istio-metrics, list-grafana-dashboards, uninstall-monitoring-config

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
Initialize-Tk @{ Name = 'install-monitoring-config'; Purpose = 'Install the toolkit''s monitoring rules - scrape configuration for Istio, Java, KEDA and Keycloak, alert rules and Grafana dashboards.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' 'monitoring-config' 'k8sname' 0 'Helm release name'
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('k', 'get', 'customresourcedefinition', 'podmonitors.monitoring.coreos.com', '-o', 'name'))) {
        Invoke-TkFail @('6', 'The Prometheus Operator is not installed (no PodMonitor CRD). Run install-prometheus first.')
    }
    $Opt['pv'] = "$(Get-TkVal 'ROOT')/helm/monitoring/values-$(Get-TkVal 'CFG.PLATFORM').yaml"
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['pv'])"))) {
        $Opt['pv'] = ''
    }
    $a = @("$($Opt['release'])", "$(Get-TkVal 'ROOT')/helm/monitoring", "$(Get-TkVal 'NS')", '')
    if ($Opt['pv']) { $a += "--values=$($Opt['pv'])" }
    Invoke-TkHelmInstall $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Prometheus picks the new scrape rules up within a minute. Check: get-prometheus-targets, then check-istio-metrics and check-java-metrics.')
    }
}

Start-Tk { Invoke-Main }
