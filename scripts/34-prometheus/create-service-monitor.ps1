# =============================================================================
# create-service-monitor.ps1 - Create or update a ServiceMonitor - tell Prometheus to scrape the pods behind a Service.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : CHANGE (modifies resources)
# Help      : .\create-service-monitor.ps1 --help   (or create-service-monitor.bat /?)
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
  create-service-monitor  (version 1.0.0, category 34-prometheus)

PURPOSE
  Create or update a ServiceMonitor - tell Prometheus to scrape the pods
  behind a Service.

SIMPLE EXPLANATION
  A ServiceMonitor is an entry on the stock-taker's route plan: 'also visit
  every shelf with THIS label, read the numbers at THAT door'.

WHEN TO USE
  - You need a new Prometheus metric.

USAGE
  Linux/macOS   ./create-service-monitor.sh --name VALUE --label VALUE --port VALUE [OPTIONS]
  Windows       create-service-monitor.bat --name VALUE --label VALUE --port VALUE [OPTIONS]
  PowerShell    .\create-service-monitor.ps1 --name VALUE --label VALUE --port VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the ServiceMonitor
  --label VALUE         Label that selects the Service, as KEY=VALUE
                        (repeatable)
  --port VALUE          NAME of the Service port that serves metrics (not
                        the number)

OPTIONAL ARGUMENTS
  --path VALUE          Path of the metrics [default: /metrics]
  --interval VALUE      Time between two scrapes [default: 30s]
  --scheme VALUE        Protocol [default: http]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./create-service-monitor.sh --namespace demo --name grocery-api --label app.kubernetes.io/name=grocery-api --port http-management --path /actuator/prometheus --dry-run
    ./create-service-monitor.sh --namespace demo --name grocery-api --label app.kubernetes.io/name=grocery-api --port http-management --path /actuator/prometheus
  Windows
    create-service-monitor.bat --namespace demo --name grocery-api --label app.kubernetes.io/name=grocery-api --port http-management --path /actuator/prometheus --dry-run
    create-service-monitor.bat --namespace demo --name grocery-api --label app.kubernetes.io/name=grocery-api --port http-management --path /actuator/prometheus

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition servicemonitors.monitoring.coreos.com -o name
  kubectl apply -f <generated manifest: ServiceMonitor>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The port is the NAME of a port in the Service (for example
  http-management), because that is what the Prometheus Operator matches.
  In a namespace with STRICT mutual TLS a direct scrape from Prometheus
  (which has no sidecar) is refused. Prefer the toolkit's way - annotations
  plus the sidecar's merged endpoint (check-prometheus-scraping) - or
  exclude the metrics port from mutual TLS on purpose.
  The ServiceMonitor lives in the namespace of the Service. The toolkit's
  Prometheus selects monitors from every namespace.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, create, patch servicemonitor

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
  get-service-monitors, check-service-monitors, get-prometheus-targets,
  check-prometheus-scraping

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
Initialize-Tk @{ Name = 'create-service-monitor'; Purpose = 'Create or update a ServiceMonitor - tell Prometheus to scrape the pods behind a Service.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the ServiceMonitor'
Add-TkArg 'label' 'multi' '' 'kv' 1 'Label that selects the Service, as KEY=VALUE (repeatable)'
Add-TkArg 'port' 'value' '' 'str' 1 'NAME of the Service port that serves metrics (not the number)'
Add-TkArg 'path' 'value' '/metrics' 'path-abs' 0 'Path of the metrics'
Add-TkArg 'interval' 'value' '30s' 'duration' 0 'Time between two scrapes'
Add-TkArg 'scheme' 'value' 'http' 'enum:http,https' 0 'Protocol'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_servicemonitor = (@'
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector:
    matchLabels:
      %{k}: %{v|q} #*label
  endpoints:
    - port: %{port}
      path: %{path|q}
      interval: %{interval}
      scheme: %{scheme}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not (Test-TkOk @('k', 'get', 'customresourcedefinition', 'servicemonitors.monitoring.coreos.com', '-o', 'name'))) {
        Invoke-TkFail @('6', 'The Prometheus Operator is not installed (no ServiceMonitor CRD). Run install-prometheus first.')
    }
    Invoke-TkApply @($Tpl_servicemonitor)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Prometheus finds the new targets within a minute: get-prometheus-targets, check-service-monitors --namespace $(Get-TkVal 'NS')")
    }
}

Start-Tk { Invoke-Main }
