# =============================================================================
# query-prometheus.ps1 - Run a PromQL query and show the current result - one row per series.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : .\query-prometheus.ps1 --help   (or query-prometheus.bat /?)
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
  query-prometheus  (version 1.0.0, category 34-prometheus)

PURPOSE
  Run a PromQL query and show the current result - one row per series.

SIMPLE EXPLANATION
  PromQL is the question you ask the stock-taker's book. 'rate(x[5m])' means
  'how fast did x grow, per second, over the last five minutes'; 'sum by
  (label)' adds the answers up per group.

WHEN TO USE
  - You need a number or a trend.

USAGE
  Linux/macOS   ./query-prometheus.sh --query VALUE [OPTIONS]
  Windows       query-prometheus.bat --query VALUE [OPTIONS]
  PowerShell    .\query-prometheus.ps1 --query VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --query VALUE         PromQL expression

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself, for example http://localhost:9090
                        (default: through the API server)
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html (default: profile value, else table)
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
    ./query-prometheus.sh --query up
    ./query-prometheus.sh --query 'sum by (destination_workload, response_code) (rate(istio_requests_total[5m]))'
    ./query-prometheus.sh --query 'sum by (namespace, pod) (increase(kube_pod_container_status_restarts_total[15m]))' --output json
  Windows
    query-prometheus.bat --query up
    query-prometheus.bat --query 'sum by (destination_workload, response_code) (rate(istio_requests_total[5m]))'
    query-prometheus.bat --query 'sum by (namespace, pod) (increase(kube_pod_container_status_restarts_total[15m]))' --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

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
  No data is not proof of health. An empty result means Prometheus has no
  such series: check the scrape targets (get-prometheus-targets) before you
  conclude anything.
  More than a hundred ready-made queries with explanations:
  docs/prometheus/Prometheus-Queries-and-Troubleshooting.md.
  Quote the query with single quotes in Bash and PowerShell. In cmd.exe use
  double quotes and write label values with single quotes inside the query -
  PromQL accepts both.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  query-prometheus-range, export-prometheus-results, get-prometheus-metrics,
  get-prometheus-targets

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
Initialize-Tk @{ Name = 'query-prometheus'; Purpose = 'Run a PromQL query and show the current result - one row per series.'; Deps = '' } $TkHelp
Add-TkArg 'prometheus-url' 'value' '' 'url' 0 'Address of Prometheus if you forward its port yourself, for example http://localhost:9090 (default: through the API server)'
Add-TkArg 'query' 'value' '' 'str' 1 'PromQL expression'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkWriteTo @("$(Get-TkVal 'TMP')/rows.tsv", 'fn', 'tk_prom', "$($Opt['query'])")
    $Opt['n'] = Get-TkValue @('fn', 'tk_file_lines', "$(Get-TkVal 'TMP')/rows.tsv")
    if ("$($Opt['n'])" -ceq '0') {
        Invoke-TkWarn @('The query returned no series. That is not proof of health: the metric may not be scraped, or a label may be spelled differently (get-prometheus-metrics, get-prometheus-targets).')
    }
    Invoke-TkTable @('SERIES,VALUE', 'fn', 'tk_file_text', "$(Get-TkVal 'TMP')/rows.tsv")
}

Start-Tk { Invoke-Main }
