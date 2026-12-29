# =============================================================================
# export-prometheus-results.ps1 - Run a PromQL query (current value or a period) and save the result to a file.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : .\export-prometheus-results.ps1 --help   (or export-prometheus-results.bat /?)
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
  export-prometheus-results  (version 1.0.0, category 34-prometheus)

PURPOSE
  Run a PromQL query (current value or a period) and save the result to a
  file.

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  saves a copy of the Prometheus metrics to a file.

WHEN TO USE
  - You want to keep, compare or share the current state.

USAGE
  Linux/macOS   ./export-prometheus-results.sh --query VALUE [OPTIONS]
  Windows       export-prometheus-results.bat --query VALUE [OPTIONS]
  PowerShell    .\export-prometheus-results.ps1 --query VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --query VALUE         PromQL expression

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself, for example http://localhost:9090
                        (default: through the API server)
  --since VALUE         Save the values over this period instead of the
                        current value
  --step VALUE          Time between two samples (with --since) [default:
                        5m]
  --output VALUE        Output format: csv, json, yaml, markdown, html
                        (default: profile value, else csv)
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
    ./export-prometheus-results.sh --query up --output-file ./output/up.csv
    ./export-prometheus-results.sh --query 'sum(rate(istio_requests_total[5m]))' --since 2h --step 1m --output-file ./output/request-rate.csv
    ./export-prometheus-results.sh --query up --output json --output-file ./output/up.json
  Windows
    export-prometheus-results.bat --query up --output-file .\output/up.csv
    export-prometheus-results.bat --query 'sum(rate(istio_requests_total[5m]))' --since 2h --step 1m --output-file .\output/request-rate.csv
    export-prometheus-results.bat --query up --output json --output-file .\output/up.json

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
  The format follows --output (csv by default; json, yaml, markdown or
  html).
  The file holds metric labels and numbers only. Labels can still name
  internal hosts and namespaces: treat the export as internal.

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
  query-prometheus, query-prometheus-range, generate-scaling-report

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
Initialize-Tk @{ Name = 'export-prometheus-results'; Purpose = 'Run a PromQL query (current value or a period) and save the result to a file.'; Deps = '' } $TkHelp
Add-TkArg 'prometheus-url' 'value' '' 'url' 0 'Address of Prometheus if you forward its port yourself, for example http://localhost:9090 (default: through the API server)'
Add-TkArg 'query' 'value' '' 'str' 1 'PromQL expression'
Add-TkArg 'since' 'value' '' 'duration' 0 'Save the values over this period instead of the current value'
Add-TkArg 'step' 'value' '5m' 'duration' 0 'Time between two samples (with --since)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:csv,json,yaml,markdown,html' 0 'Output format: csv, json, yaml, markdown, html (default: profile value, else csv)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('output-file')
    if ($Opt['since']) {
        Invoke-TkWriteTo @("$(Get-TkVal 'TMP')/rows.tsv", 'fn', 'tk_prom_range', "$($Opt['query'])", "$($Opt['since'])", "$($Opt['step'])")
    } else {
        Invoke-TkWriteTo @("$(Get-TkVal 'TMP')/rows.tsv", 'fn', 'tk_prom', "$($Opt['query'])")
    }
    $Opt['n'] = Get-TkValue @('fn', 'tk_file_lines', "$(Get-TkVal 'TMP')/rows.tsv")
    if ("$($Opt['n'])" -ceq '0') {
        Invoke-TkWarn @('The query returned no data. That is not proof of health: check the metric name, the labels and the scrape targets (get-prometheus-targets).')
    }
    if ($Opt['since']) {
        Invoke-TkTable @('SERIES,TIME,VALUE', 'fn', 'tk_file_text', "$(Get-TkVal 'TMP')/rows.tsv")
    } else {
        Invoke-TkTable @('SERIES,VALUE', 'fn', 'tk_file_text', "$(Get-TkVal 'TMP')/rows.tsv")
    }
}

Start-Tk { Invoke-Main }
