# =============================================================================
# install-grafana.ps1 - Install a standalone Grafana (only for clusters that do not already have the one from the monitoring stack).
#
# Category  : 35-grafana (Grafana dashboards)
# Operation : CHANGE (modifies resources)
# Help      : .\install-grafana.ps1 --help   (or install-grafana.bat /?)
#
# Generated from registry/35-grafana.yaml by tools/generate.py.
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
  install-grafana  (version 1.0.0, category 35-grafana)

PURPOSE
  Install a standalone Grafana (only for clusters that do not already have
  the one from the monitoring stack).

SIMPLE EXPLANATION
  Grafana is like the manager's dashboard on the office wall: charts drawn
  from the activity records. This script installs the pinned version of the
  Grafana dashboards with Helm and waits until it is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-grafana.sh [OPTIONS]
  Windows       install-grafana.bat [OPTIONS]
  PowerShell    .\install-grafana.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./install-grafana.sh --dry-run
    ./install-grafana.sh
  Windows
    install-grafana.bat --dry-run
    install-grafana.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get deployments --namespace=<monitoring_namespace>
  --selector=app.kubernetes.io/name=grafana -o name
  helm status <release> --namespace=<monitoring_namespace> --output=json
  kubectl create namespace <monitoring_namespace> --dry-run=client -o yaml | kubectl apply -f -
  kubectl get secret grafana-admin --namespace=<monitoring_namespace> -o name
  helm upgrade --install <pinned grafana chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  install-prometheus already includes Grafana. Use this script only when
  Prometheus comes from elsewhere (for example the Azure managed service).
  Settings: config/values/grafana.yaml - ClusterIP Service, password from
  the Secret grafana-admin, dashboards and data sources from labelled
  ConfigMaps.
  Without persistent storage, changes made in the Grafana user interface are
  lost when the pod restarts. Dashboards from ConfigMaps come back by
  themselves.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list deployments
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
  create-grafana-admin-secret, configure-grafana-datasource,
  get-grafana-status, uninstall-grafana, install-prometheus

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
  docs/28-Grafana-Dashboards.md
  https://grafana.com/docs/grafana/latest/administration/provisioning/
  https://github.com/grafana-community/helm-charts/tree/main/charts/grafana
  https://grafana.com/docs/grafana/latest/dashboards/
============================================================
'@
Initialize-Tk @{ Name = 'install-grafana'; Purpose = 'Install a standalone Grafana (only for clusters that do not already have the one from the monitoring stack).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['have'] = Get-TkValueTry @('k', 'get', 'deployments', "--namespace=$(Get-TkVal 'CFG.MONITORING_NAMESPACE')", '--selector=app.kubernetes.io/name=grafana', '-o', 'name')
    $Opt['rel'] = Get-TkValueTry @('h', 'status', "$(Get-TkVal 'VER.grafana.release')", "--namespace=$(Get-TkVal 'CFG.MONITORING_NAMESPACE')", '--output=json')
    if (($Opt['have']) -and (-not $Opt['rel'])) {
        Invoke-TkFail @('17', "Grafana already runs in namespace $(Get-TkVal 'CFG.MONITORING_NAMESPACE') ($($Opt['have'])), installed by something else - usually the monitoring stack of install-prometheus. A second Grafana is not needed.")
    }
    Invoke-TkCensure @("Namespace $(Get-TkVal 'CFG.MONITORING_NAMESPACE')", 'namespace', "$(Get-TkVal 'CFG.MONITORING_NAMESPACE')")
    if (-not (Test-TkOk @('k', 'get', 'secret', 'grafana-admin', "--namespace=$(Get-TkVal 'CFG.MONITORING_NAMESPACE')", '-o', 'name'))) {
        if (-not $Opt['dry-run']) {
            Invoke-TkFail @('6', "Secret grafana-admin is missing in namespace $(Get-TkVal 'CFG.MONITORING_NAMESPACE'). Run create-grafana-admin-secret first.")
        }
        Invoke-TkNote @('PREVIEW: the Secret grafana-admin does not exist yet. A real installation stops here until create-grafana-admin-secret has run.')
    }
    Invoke-TkHelmComponent @('grafana')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: configure-grafana-datasource (point it at your Prometheus), then import-grafana-dashboard or install-monitoring-config.')
    }
}

Start-Tk { Invoke-Main }
