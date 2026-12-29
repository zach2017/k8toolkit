# =============================================================================
# get-prometheus-status.ps1 - Show a one-page health summary of Prometheus - pods, readiness, scrape targets and firing alerts.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : .\get-prometheus-status.ps1 --help   (or get-prometheus-status.bat /?)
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
  get-prometheus-status  (version 1.0.0, category 34-prometheus)

PURPOSE
  Show a one-page health summary of Prometheus - pods, readiness, scrape
  targets and firing alerts.

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  reads the current Prometheus metrics and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current Prometheus metrics.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-prometheus-status.sh [OPTIONS]
  Windows       get-prometheus-status.bat [OPTIONS]
  PowerShell    .\get-prometheus-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself, for example http://localhost:9090
                        (default: through the API server)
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
    ./get-prometheus-status.sh
    ./get-prometheus-status.sh --output json
    ./get-prometheus-status.sh --prometheus-url http://localhost:9090
  Windows
    get-prometheus-status.bat
    get-prometheus-status.bat --output json
    get-prometheus-status.bat --prometheus-url http://localhost:9090

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get customresourcedefinition prometheuses.monitoring.coreos.com -o name
  kubectl get prometheuses.monitoring.coreos.com -o name
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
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
  get, list customresourcedefinition
  get, list prometheuses
  get, list pods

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
  get-prometheus-pods, get-prometheus-targets, get-prometheus-alerts,
  check-prometheus-scraping, install-prometheus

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
Initialize-Tk @{ Name = 'get-prometheus-status'; Purpose = 'Show a one-page health summary of Prometheus - pods, readiness, scrape targets and firing alerts.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'prometheus-url' 'value' '' 'url' 0 'Address of Prometheus if you forward its port yourself, for example http://localhost:9090 (default: through the API server)'
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{$r := "False"}}{{range .status.conditions}}{{if eq .type "Ready"}}{{$r = .status}}{{end}}{{end}}{{if and (ne $r "True") (ne .status.phase "Succeeded")}}{{$n}} ({{.status.phase}}){{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Prometheus status')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The Prometheus Operator CRDs are installed', 'ok', '', '6', 'No Prometheus CRD: the monitoring stack is not installed.', 'install-prometheus', 'k', 'get', 'customresourcedefinition', 'prometheuses.monitoring.coreos.com', '-o', 'name')
    Invoke-TkCheck @('A Prometheus server is defined', 'nonempty', '', '6', 'No Prometheus object in the namespace.', 'install-prometheus', 'kn', 'get', 'prometheuses.monitoring.coreos.com', '-o', 'name')
    Invoke-TkCheck @('Every pod in the namespace is ready', 'empty', '', '15', 'Pods of the monitoring stack that are not ready.', 'get-prometheus-pods describe-pod get-pod-logs', 'tpl', $Tpl_not_ready_pods, 'pods')
    Invoke-TkCheck @('Prometheus answers', 'ok', '', '15', 'Prometheus did not answer its readiness address.', 'get-prometheus-pods port-forward-prometheus', 'fn', 'tk_prom_ready')
    Invoke-TkStat @('Scrape targets that are up', 'targetsUp', 'count', 'fn', 'tk_prom_targets', 'up')
    Invoke-TkCheck @('No scrape target is down', 'empty', '', '20', 'Prometheus cannot collect from these targets, so their metrics are MISSING (not zero).', 'get-prometheus-targets check-prometheus-targets', 'fn', 'tk_prom_targets', 'down')
    Invoke-TkWcheck @('No alert is firing or pending', 'empty', '', '20', 'Alerts need attention.', 'get-prometheus-alerts', 'fn', 'tk_prom_alerts')
    Invoke-TkShow @('Version', 'fn', 'tk_prom', 'count by (version) (prometheus_build_info)')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
