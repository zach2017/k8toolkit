# =============================================================================
# install-prometheus.ps1 - Install the Prometheus monitoring stack (Prometheus Operator, Prometheus, Alertmanager, kube-state-metrics, node exporter and Grafana) with the kube-prometheus-stack chart.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : CHANGE (modifies resources)
# Help      : .\install-prometheus.ps1 --help   (or install-prometheus.bat /?)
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
  install-prometheus  (version 1.0.0, category 34-prometheus)

PURPOSE
  Install the Prometheus monitoring stack (Prometheus Operator, Prometheus,
  Alertmanager, kube-state-metrics, node exporter and Grafana) with the
  kube-prometheus-stack chart.

SIMPLE EXPLANATION
  Prometheus is the store's stock-taker: every 30 seconds it walks past
  every shelf (every pod), reads the numbers on the labels (the metrics) and
  writes them into its book with the time. Grafana draws charts from the
  book; Alertmanager rings the bell.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-prometheus.sh [OPTIONS]
  Windows       install-prometheus.bat [OPTIONS]
  PowerShell    .\install-prometheus.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --force               Install although another Prometheus Operator seems
                        to exist in the cluster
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
    ./install-prometheus.sh --dry-run
    ./install-prometheus.sh
    ./install-prometheus.sh --profile kind --timeout 15m
  Windows
    install-prometheus.bat --dry-run
    install-prometheus.bat
    install-prometheus.bat --profile kind --timeout 15m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<monitoring_namespace> --output=json
  kubectl get customresourcedefinition prometheuses.monitoring.coreos.com -o name
  kubectl create namespace <monitoring_namespace> --dry-run=client -o yaml | kubectl apply -f -
  kubectl get secret grafana-admin --namespace=<monitoring_namespace> -o name
  helm upgrade --install <pinned prometheus chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  Helm release name: monitoring (from config/versions.yaml). Settings:
  config/values/prometheus.yaml plus a file for your platform (kind,
  docker-desktop, aks).
  The stack selects EVERY ServiceMonitor, PodMonitor and PrometheusRule in
  the cluster, not only its own, so the toolkit's monitoring chart is picked
  up.
  On Azure AKS consider the managed service for Prometheus instead
  (get-aks-monitoring-status). This chart stores data inside the cluster and
  keeps it for two days by default.
  Nothing is exposed outside the cluster. Reach the user interfaces with
  port-forward-prometheus and port-forward-grafana.
  The first installation downloads several images and can take five to ten
  minutes.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, create, patch namespace
  get, list secret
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
  create-grafana-admin-secret, get-prometheus-status,
  install-monitoring-config, port-forward-prometheus, uninstall-prometheus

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
Initialize-Tk @{ Name = 'install-prometheus'; Purpose = 'Install the Prometheus monitoring stack (Prometheus Operator, Prometheus, Alertmanager, kube-state-metrics, node exporter and Grafana) with the kube-prometheus-stack chart.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'force' 'flag' '' '' 0 'Install although another Prometheus Operator seems to exist in the cluster'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['rel'] = Get-TkValueTry @('h', 'status', "$(Get-TkVal 'VER.prometheus.release')", "--namespace=$(Get-TkVal 'CFG.MONITORING_NAMESPACE')", '--output=json')
    if (-not $Opt['rel']) {
        if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'prometheuses.monitoring.coreos.com', '-o', 'name'))) {
            if (-not $Opt['force']) {
                Invoke-TkFail @('17', "A Prometheus Operator already exists in this cluster (its CRDs are installed), but not as this toolkit's release '$(Get-TkVal 'VER.prometheus.release')' in namespace $(Get-TkVal 'CFG.MONITORING_NAMESPACE'). Two operators fight over the same objects. Use the existing one (install-monitoring-config works with it), or pass --force.")
            }
            Invoke-TkWarn @('Another Prometheus Operator seems to exist. Installing a second one because of --force.')
        }
    }
    Invoke-TkCensure @("Namespace $(Get-TkVal 'CFG.MONITORING_NAMESPACE')", 'namespace', "$(Get-TkVal 'CFG.MONITORING_NAMESPACE')")
    if (-not (Test-TkOk @('k', 'get', 'secret', 'grafana-admin', "--namespace=$(Get-TkVal 'CFG.MONITORING_NAMESPACE')", '-o', 'name'))) {
        if (-not $Opt['dry-run']) {
            Invoke-TkFail @('6', "Secret grafana-admin is missing in namespace $(Get-TkVal 'CFG.MONITORING_NAMESPACE'). Run create-grafana-admin-secret first; the chart reads Grafana's administrator password from it.")
        }
        Invoke-TkNote @('PREVIEW: the Secret grafana-admin does not exist yet. A real installation stops here until create-grafana-admin-secret has run.')
    }
    Invoke-TkHelmComponent @('prometheus')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: get-prometheus-status, then install-monitoring-config (scrape rules, alerts and dashboards for Istio, Java, KEDA and Keycloak).')
    }
}

Start-Tk { Invoke-Main }
