# =============================================================================
# configure-grafana-datasource.ps1 - Add or update a Grafana data source (Prometheus, Jaeger, Loki or Tempo) through a labelled ConfigMap.
#
# Category  : 35-grafana (Grafana dashboards)
# Operation : CHANGE (modifies resources)
# Help      : .\configure-grafana-datasource.ps1 --help   (or configure-grafana-datasource.bat /?)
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
  configure-grafana-datasource  (version 1.0.0, category 35-grafana)

PURPOSE
  Add or update a Grafana data source (Prometheus, Jaeger, Loki or Tempo)
  through a labelled ConfigMap.

SIMPLE EXPLANATION
  Grafana is like the manager's dashboard on the office wall: charts drawn
  from the activity records. This script sets up the Grafana dashboards so
  the parts of the platform work together.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-grafana-datasource.sh --name VALUE --type VALUE --url VALUE [OPTIONS]
  Windows       configure-grafana-datasource.bat --name VALUE --type VALUE --url VALUE [OPTIONS]
  PowerShell    .\configure-grafana-datasource.ps1 --name VALUE --type VALUE --url VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Short name, also used as the data source's unique id
  --type VALUE          Kind of data source
  --url VALUE           Address of the data source inside the cluster

OPTIONAL ARGUMENTS
  --title VALUE         Name shown in Grafana (default: the short name)
  --default             Make it Grafana's default data source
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
    ./configure-grafana-datasource.sh --name jaeger --type jaeger --url http://jaeger.monitoring.svc.cluster.local:16686 --dry-run
    ./configure-grafana-datasource.sh --name jaeger --type jaeger --url http://jaeger.monitoring.svc.cluster.local:16686
    ./configure-grafana-datasource.sh --name prometheus-main --type prometheus --url http://prometheus-operated.monitoring.svc.cluster.local:9090 --default
  Windows
    configure-grafana-datasource.bat --name jaeger --type jaeger --url http://jaeger.monitoring.svc.cluster.local:16686 --dry-run
    configure-grafana-datasource.bat --name jaeger --type jaeger --url http://jaeger.monitoring.svc.cluster.local:16686
    configure-grafana-datasource.bat --name prometheus-main --type prometheus --url http://prometheus-operated.monitoring.svc.cluster.local:9090 --default

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: ConfigMap>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The monitoring stack already provides a default data source named
  Prometheus; add --default only on a standalone Grafana.
  The data source is marked not editable in the user interface: change it by
  running this script again, so the change can be repeated.
  No user names or passwords are written. For a data source that needs
  credentials, put them in a Secret and reference them with Grafana's
  secureJsonData and environment variables; never put them in a ConfigMap.
  Needs the Grafana sidecars for dashboards and data sources. The toolkit's
  values switch them on (config/values/prometheus.yaml and
  config/values/grafana.yaml).
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch configmap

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
  get-grafana-datasources, get-grafana-status, install-jaeger,
  get-grafana-logs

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
Initialize-Tk @{ Name = 'configure-grafana-datasource'; Purpose = 'Add or update a Grafana data source (Prometheus, Jaeger, Loki or Tempo) through a labelled ConfigMap.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Short name, also used as the data source''s unique id'
Add-TkArg 'type' 'value' '' 'enum:prometheus,jaeger,loki,tempo' 1 'Kind of data source'
Add-TkArg 'url' 'value' '' 'url' 1 'Address of the data source inside the cluster'
Add-TkArg 'title' 'value' '' 'str' 0 'Name shown in Grafana (default: the short name)'
Add-TkArg 'default' 'flag' '' '' 0 'Make it Grafana''s default data source'
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_datasource = (@'
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-datasource-%{name}
  labels:
    grafana_datasource: "1"
    app.kubernetes.io/managed-by: k8s-platform-toolkit
data:
  datasource-%{name}.yaml: |
    apiVersion: 1
    datasources:
      - name: %{title|q}
        type: %{type}
        uid: %{name}
        access: proxy
        url: %{url|q}
        isDefault: true #?default
        isDefault: false #?!default
        editable: false
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['title']) { $Opt['title'] = "$($Opt['name'])" }
    Invoke-TkApply @($Tpl_datasource)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Grafana loads it within a minute. If it does not appear, look at get-grafana-logs (container grafana-sc-datasources).')
    }
}

Start-Tk { Invoke-Main }
