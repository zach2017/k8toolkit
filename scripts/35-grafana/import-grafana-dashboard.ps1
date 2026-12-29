# =============================================================================
# import-grafana-dashboard.ps1 - Load a dashboard (a JSON file exported from Grafana) into Grafana through a labelled ConfigMap.
#
# Category  : 35-grafana (Grafana dashboards)
# Operation : CHANGE (modifies resources)
# Help      : .\import-grafana-dashboard.ps1 --help   (or import-grafana-dashboard.bat /?)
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
  import-grafana-dashboard  (version 1.0.0, category 35-grafana)

PURPOSE
  Load a dashboard (a JSON file exported from Grafana) into Grafana through
  a labelled ConfigMap.

SIMPLE EXPLANATION
  Grafana is like the manager's dashboard on the office wall: charts drawn
  from the activity records. This script loads saved Grafana dashboards into
  the target system.

WHEN TO USE
  - Moving configuration between environments.

USAGE
  Linux/macOS   ./import-grafana-dashboard.sh --name VALUE --file VALUE [OPTIONS]
  Windows       import-grafana-dashboard.bat --name VALUE --file VALUE [OPTIONS]
  PowerShell    .\import-grafana-dashboard.ps1 --name VALUE --file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Short name for the dashboard
  --file VALUE          Dashboard JSON file

OPTIONAL ARGUMENTS
  --folder VALUE        Grafana folder to put it in [default: Imported]
  --namespace VALUE     Namespace of the component (default: profile value
                        MONITORING_NAMESPACE)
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
    ./import-grafana-dashboard.sh --name java-applications --file ./helm/monitoring/dashboards/java-applications.json --folder Toolkit --dry-run
    ./import-grafana-dashboard.sh --name my-board --file ./my-board.json
  Windows
    import-grafana-dashboard.bat --name java-applications --file .\helm/monitoring/dashboards/java-applications.json --folder Toolkit --dry-run
    import-grafana-dashboard.bat --name my-board --file .\my-board.json

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create configmap grafana-dashboard-<name> --from-file=<name>.json=<file> --dry-run=client
  -o yaml | kubectl apply -f -
  kubectl label configmap grafana-dashboard-<name> grafana_dashboard=1
  app.kubernetes.io/managed-by=k8s-platform-toolkit --overwrite (adds --dry-run=server with
  --dry-run)
  kubectl annotate configmap grafana-dashboard-<name> grafana_folder=<folder> --overwrite (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Export a dashboard in Grafana with Share > Export > 'Export for sharing
  externally', so the data source is a variable and not a fixed id.
  A ConfigMap holds at most about 1 MiB; very large dashboards do not fit.
  Invalid JSON is not refused here - Grafana reports it in its log
  (get-grafana-logs, container grafana-sc-dashboard).
  The toolkit's own five dashboards are installed by
  install-monitoring-config; you do not need to import them one by one.
  Needs the Grafana sidecars for dashboards and data sources. The toolkit's
  values switch them on (config/values/prometheus.yaml and
  config/values/grafana.yaml).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch configmap
  patch configmap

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
  list-grafana-dashboards, install-monitoring-config, get-grafana-logs,
  port-forward-grafana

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
Initialize-Tk @{ Name = 'import-grafana-dashboard'; Purpose = 'Load a dashboard (a JSON file exported from Grafana) into Grafana through a labelled ConfigMap.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Short name for the dashboard'
Add-TkArg 'file' 'value' '' 'file' 1 'Dashboard JSON file'
Add-TkArg 'folder' 'value' 'Imported' 'str' 0 'Grafana folder to put it in'
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkEnsure @("Create or update configmap/grafana-dashboard-$($Opt['name']) from $($Opt['file'])", 'configmap', "grafana-dashboard-$($Opt['name'])", "--from-file=$($Opt['name']).json=$($Opt['file'])")
    Invoke-TkMutate @("Label configmap/grafana-dashboard-$($Opt['name']) so that Grafana loads it", 'label', 'configmap', "grafana-dashboard-$($Opt['name'])", 'grafana_dashboard=1', 'app.kubernetes.io/managed-by=k8s-platform-toolkit', '--overwrite')
    Invoke-TkMutate @("Put it into the Grafana folder '$($Opt['folder'])'", 'annotate', 'configmap', "grafana-dashboard-$($Opt['name'])", "grafana_folder=$($Opt['folder'])", '--overwrite')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Grafana loads it within a minute: list-grafana-dashboards, then port-forward-grafana.')
    }
}

Start-Tk { Invoke-Main }
