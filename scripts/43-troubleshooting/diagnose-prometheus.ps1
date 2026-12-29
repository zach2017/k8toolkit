# =============================================================================
# diagnose-prometheus.ps1 - Diagnose monitoring - is Prometheus up, does it scrape, and what is it missing?
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-prometheus.ps1 --help   (or diagnose-prometheus.bat /?)
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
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
  diagnose-prometheus  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose monitoring - is Prometheus up, does it scrape, and what is it
  missing?

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-prometheus.sh [OPTIONS]
  Windows       diagnose-prometheus.bat [OPTIONS]
  PowerShell    .\diagnose-prometheus.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself (default: through the API server)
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
    ./diagnose-prometheus.sh
    ./diagnose-prometheus.sh --prometheus-url http://localhost:9090
  Windows
    diagnose-prometheus.bat
    diagnose-prometheus.bat --prometheus-url http://localhost:9090

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get customresourcedefinition prometheuses.monitoring.coreos.com -o name
  kubectl get pods -o go-template=<fields>
  kubectl get persistentvolumeclaims -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A missing metric is never proof of health. If a dashboard is empty, first
  check the target list, then the metric name, then the labels
  (docs/prometheus/Prometheus-Queries-and-Troubleshooting.md).
  The Bash version needs jq for the Prometheus checks.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list customresourcedefinition
  get, list pods
  get, list persistentvolumeclaims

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
  get-prometheus-status, get-prometheus-targets, check-prometheus-targets,
  check-prometheus-scraping, check-istio-metrics, check-java-metrics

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'diagnose-prometheus'; Purpose = 'Diagnose monitoring - is Prometheus up, does it scrape, and what is it missing?'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'prometheus-url' 'value' '' 'url' 0 'Address of Prometheus if you forward its port yourself (default: through the API server)'
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_pvc_unbound = (@'
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}} (class {{with .spec.storageClassName}}{{.}}{{else}}default{{end}}, {{.spec.resources.requests.storage}}){{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Prometheus diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The Prometheus Operator CRDs are installed', 'ok', '', '6', 'The monitoring stack is not installed.', 'install-prometheus', 'k', 'get', 'customresourcedefinition', 'prometheuses.monitoring.coreos.com', '-o', 'name')
    Invoke-TkCheck @('Every pod of the monitoring stack is ready', 'empty', '', '15', 'Monitoring components that are not ready.', 'get-prometheus-pods get-prometheus-logs', 'tpl', $Tpl_not_ready_pods, 'pods')
    Invoke-TkCheck @('Its volume claims are Bound', 'empty', '', '15', 'Prometheus waits for storage.', 'diagnose-storage', 'tpl', $Tpl_pvc_unbound, 'persistentvolumeclaims')
    Invoke-TkCheck @('Prometheus answers', 'ok', '', '15', 'Prometheus did not answer its readiness address (through the API server''s service proxy). No answer also happens when you lack the ''services/proxy'' permission: then use --prometheus-url with a port-forward.', 'port-forward-prometheus get-prometheus-pods', 'fn', 'tk_prom_ready')
    Invoke-TkCheck @('Prometheus has targets that are up', 'nonempty', '', '6', 'It scrapes nothing: no ServiceMonitor or PodMonitor matches anything.', 'install-monitoring-config get-service-monitors get-pod-monitors', 'fn', 'tk_prom_targets', 'up')
    Invoke-TkCheck @('No scrape target is down', 'empty', '', '15', 'Metrics from these targets are MISSING since the last successful scrape. Dashboards show gaps or stale values - never read that as ''quiet''.', 'get-prometheus-targets check-prometheus-scraping', 'fn', 'tk_prom_targets', 'down')
    Invoke-TkWcheck @('No rule fails to evaluate', 'empty', '', '20', 'Rules whose query is broken; their alerts can never fire.', 'get-prometheus-rules', 'grep', 'err', 'fn', 'tk_prom_rules')
    Invoke-TkWcheck @('No alert is firing', 'empty', '', '20', 'Alerts that are pending or firing.', 'get-prometheus-alerts', 'fn', 'tk_prom_alerts')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
