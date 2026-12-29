# =============================================================================
# check-service-monitors.ps1 - Check the ServiceMonitors of a namespace - does each one select a Service, and does that Service have the named port?
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : .\check-service-monitors.ps1 --help   (or check-service-monitors.bat /?)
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
  check-service-monitors  (version 1.0.0, category 34-prometheus)

PURPOSE
  Check the ServiceMonitors of a namespace - does each one select a Service,
  and does that Service have the named port?

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  inspects the Prometheus metrics and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-service-monitors.sh [OPTIONS]
  Windows       check-service-monitors.bat [OPTIONS]
  PowerShell    .\check-service-monitors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        MONITORING_NAMESPACE)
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
    ./check-service-monitors.sh --namespace demo
    ./check-service-monitors.sh --namespace monitoring --output json
  Windows
    check-service-monitors.bat --namespace demo
    check-service-monitors.bat --namespace monitoring --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get customresourcedefinition servicemonitors.monitoring.coreos.com -o name
  kubectl get servicemonitors.monitoring.coreos.com -o go-template=<fields>
  kubectl get services -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Compare the two evidence lists by eye: every selector label of a monitor
  must be on a Service, and the monitor's port must be among that Service's
  port NAMES. The definitive answer is the target list of Prometheus
  (get-prometheus-targets): a monitor that matches nothing produces no
  target there.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list customresourcedefinition
  get, list servicemonitors
  get, list services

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
  get-service-monitors, create-service-monitor, get-prometheus-targets,
  get-service-selectors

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
Initialize-Tk @{ Name = 'check-service-monitors'; Purpose = 'Check the ServiceMonitors of a namespace - does each one select a Service, and does that Service have the named port?'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('ServiceMonitor check')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The ServiceMonitor CRD is installed', 'ok', '', '6', 'The Prometheus Operator is not installed.', 'install-prometheus', 'k', 'get', 'customresourcedefinition', 'servicemonitors.monitoring.coreos.com', '-o', 'name')
    Invoke-TkStat @('ServiceMonitors in the namespace', 'serviceMonitors', 'count', 'kn', 'get', 'servicemonitors.monitoring.coreos.com', '-o', 'name')
    Invoke-TkEvidence @('ServiceMonitors (name: selector -> ports)', 'tpl', '{{range .items}}{{.metadata.name}}: {{range $k, $v := .spec.selector.matchLabels}}{{$k}}={{$v}} {{end}}-> {{range .spec.endpoints}}{{.port}}{{with .path}}{{.}}{{end}} {{end}}{{"\n"}}{{end}}', 'servicemonitors.monitoring.coreos.com')
    Invoke-TkEvidence @('Services (name: labels | port names)', 'tpl', '{{range .items}}{{.metadata.name}}: {{range $k, $v := .metadata.labels}}{{$k}}={{$v}} {{end}}| {{range .spec.ports}}{{.name}} {{end}}{{"\n"}}{{end}}', 'services')
    Invoke-TkCheck @('Every ServiceMonitor names its port', 'empty', '', '8', 'ServiceMonitor endpoints without a port name. The operator matches ports by NAME.', 'create-service-monitor', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.endpoints}}{{if not .port}}{{if not .targetPort}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'servicemonitors.monitoring.coreos.com')
    Invoke-TkCheck @('Every ServiceMonitor has a selector', 'empty', '', '8', 'ServiceMonitors with an empty selector match EVERY Service in their namespaces.', 'create-service-monitor', 'tpl', '{{range .items}}{{if not .spec.selector.matchLabels}}{{if not .spec.selector.matchExpressions}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}', 'servicemonitors.monitoring.coreos.com')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
