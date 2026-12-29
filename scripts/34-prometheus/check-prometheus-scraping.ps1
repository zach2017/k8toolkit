# =============================================================================
# check-prometheus-scraping.ps1 - Check whether the pods of a namespace are scraped by Prometheus, and why not if they are missing.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : .\check-prometheus-scraping.ps1 --help   (or check-prometheus-scraping.bat /?)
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
  check-prometheus-scraping  (version 1.0.0, category 34-prometheus)

PURPOSE
  Check whether the pods of a namespace are scraped by Prometheus, and why
  not if they are missing.

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  inspects the Prometheus metrics and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-prometheus-scraping.sh [OPTIONS]
  Windows       check-prometheus-scraping.bat [OPTIONS]
  PowerShell    .\check-prometheus-scraping.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself, for example http://localhost:9090
                        (default: through the API server)
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./check-prometheus-scraping.sh --namespace demo
    ./check-prometheus-scraping.sh --namespace identity --output json
  Windows
    check-prometheus-scraping.bat --namespace demo
    check-prometheus-scraping.bat --namespace identity --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  How the toolkit scrapes applications: each pod announces its metrics with
  the annotations prometheus.io/scrape, /port and /path; the Istio sidecar
  merges them with its own on port 15020; one PodMonitor
  (envoy-stats-monitor) collects that port from every pod with a sidecar.
  So a pod is missing when it has no sidecar, when the annotations are
  absent, or when the monitoring chart is not installed.
  Prometheus is reached through the API server's service proxy
  (PROMETHEUS_SERVICE in your profile, by default prometheus-operated:9090
  in the monitoring namespace). Needs the permission 'get services/proxy'
  there, or --prometheus-url.
  No data is not proof of health. An empty result means Prometheus has no
  such series: check the scrape targets (get-prometheus-targets) before you
  conclude anything.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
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
  get-prometheus-targets, check-java-metrics, get-pod-monitors,
  create-service-monitor, verify-sidecars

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
Initialize-Tk @{ Name = 'check-prometheus-scraping'; Purpose = 'Check whether the pods of a namespace are scraped by Prometheus, and why not if they are missing.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'prometheus-url' 'value' '' 'url' 0 'Address of Prometheus if you forward its port yourself, for example http://localhost:9090 (default: through the API server)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Prometheus scraping check')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('Prometheus answers', 'ok', '', '15', 'Prometheus did not answer.', 'get-prometheus-status', 'fn', 'tk_prom_ready')
    Invoke-TkStat @('Running pods in the namespace', 'pods', 'count', 'kn', 'get', 'pods', '--field-selector=status.phase=Running', '-o', 'name')
    Invoke-TkCheck @('Prometheus has targets in this namespace', 'nonempty', '', '6', 'Prometheus scrapes nothing in this namespace. No ServiceMonitor or PodMonitor matches its pods.', 'get-pod-monitors get-service-monitors install-monitoring-config', 'fn', 'tk_prom', "count by (pod) (up{namespace=`"$(Get-TkVal 'NS')`"})")
    Invoke-TkCheck @('Every target in this namespace is up', 'empty', '', '15', 'Targets in this namespace that fail to scrape.', 'get-prometheus-targets', 'fn', 'tk_prom', "up{namespace=`"$(Get-TkVal 'NS')`"} == 0")
    Invoke-TkEvidence @('Pods and their scrape annotations (pod: scrape port path)', 'tpl', '{{range .items}}{{.metadata.name}}: {{with .metadata.annotations}}{{with index . "prometheus.io/scrape"}}{{.}}{{end}} {{with index . "prometheus.io/port"}}{{.}}{{end}} {{with index . "prometheus.io/path"}}{{.}}{{end}}{{end}}{{"\n"}}{{end}}', 'pods')
    Invoke-TkWcheck @('Every running pod has a sidecar (the toolkit scrapes applications through it)', 'empty', '', '20', 'Pods without an istio-proxy container are not covered by the PodMonitor envoy-stats-monitor. Scrape them with their own monitor (create-service-monitor), or add the namespace to directPodMonitors in helm/monitoring.', 'create-service-monitor verify-sidecars', 'tpl', '{{range .items}}{{if eq .status.phase "Running"}}{{$n := .metadata.name}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}', 'pods')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
