# =============================================================================
# query-prometheus-range.ps1 - Run a PromQL query over a period and show the values over time.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : .\query-prometheus-range.ps1 --help   (or query-prometheus-range.bat /?)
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
  query-prometheus-range  (version 1.0.0, category 34-prometheus)

PURPOSE
  Run a PromQL query over a period and show the values over time.

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  asks a question about the Prometheus metrics and prints the answer.

WHEN TO USE
  - You need a number or a trend.

USAGE
  Linux/macOS   ./query-prometheus-range.sh --query VALUE [OPTIONS]
  Windows       query-prometheus-range.bat --query VALUE [OPTIONS]
  PowerShell    .\query-prometheus-range.ps1 --query VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --query VALUE         PromQL expression

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself, for example http://localhost:9090
                        (default: through the API server)
  --since VALUE         How far back to look [default: 1h]
  --step VALUE          Time between two samples [default: 5m]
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
    ./query-prometheus-range.sh --query 'sum(rate(istio_requests_total[5m]))' --since 1h --step 5m
    ./query-prometheus-range.sh --query 'sum by (deployment) (kube_deployment_status_replicas_available{namespace="demo"})' --since 30m --step 1m --output csv
  Windows
    query-prometheus-range.bat --query 'sum(rate(istio_requests_total[5m]))' --since 1h --step 5m
    query-prometheus-range.bat --query 'sum by (deployment) (kube_deployment_status_replicas_available{namespace="demo"})' --since 30m --step 1m --output csv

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
  Prometheus returns at most 11000 samples per series: choose --step so that
  since / step stays below that.
  Times are UTC.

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
  query-prometheus, export-prometheus-results, generate-scaling-report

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
Initialize-Tk @{ Name = 'query-prometheus-range'; Purpose = 'Run a PromQL query over a period and show the values over time.'; Deps = '' } $TkHelp
Add-TkArg 'prometheus-url' 'value' '' 'url' 0 'Address of Prometheus if you forward its port yourself, for example http://localhost:9090 (default: through the API server)'
Add-TkArg 'query' 'value' '' 'str' 1 'PromQL expression'
Add-TkArg 'since' 'value' '1h' 'duration' 0 'How far back to look'
Add-TkArg 'step' 'value' '5m' 'duration' 0 'Time between two samples'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkWriteTo @("$(Get-TkVal 'TMP')/rows.tsv", 'fn', 'tk_prom_range', "$($Opt['query'])", "$($Opt['since'])", "$($Opt['step'])")
    $Opt['n'] = Get-TkValue @('fn', 'tk_file_lines', "$(Get-TkVal 'TMP')/rows.tsv")
    if ("$($Opt['n'])" -ceq '0') {
        Invoke-TkWarn @('The query returned no series for this period. That is not proof of health: the metric may not have been scraped then (get-prometheus-targets).')
    }
    Invoke-TkTable @('SERIES,TIME,VALUE', 'fn', 'tk_file_text', "$(Get-TkVal 'TMP')/rows.tsv")
}

Start-Tk { Invoke-Main }
