# =============================================================================
# get-prometheus-metrics.ps1 - List the names of the metrics Prometheus knows, optionally only those that match a pattern.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : .\get-prometheus-metrics.ps1 --help   (or get-prometheus-metrics.bat /?)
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
  get-prometheus-metrics  (version 1.0.0, category 34-prometheus)

PURPOSE
  List the names of the metrics Prometheus knows, optionally only those that
  match a pattern.

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  reads the current Prometheus metrics and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current Prometheus metrics.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-prometheus-metrics.sh [OPTIONS]
  Windows       get-prometheus-metrics.bat [OPTIONS]
  PowerShell    .\get-prometheus-metrics.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself, for example http://localhost:9090
                        (default: through the API server)
  --match VALUE         Regular expression the metric name must match, for
                        example ^istio_ [default: .]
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
    ./get-prometheus-metrics.sh --match ^istio_
    ./get-prometheus-metrics.sh --match jvm_
    ./get-prometheus-metrics.sh --match keda --output json
  Windows
    get-prometheus-metrics.bat --match ^istio_
    get-prometheus-metrics.bat --match jvm_
    get-prometheus-metrics.bat --match keda --output json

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
  A name appears here once at least one target has delivered it. A name that
  is missing was never scraped - see what that means in
  docs/27-Prometheus-Queries.md.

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
  query-prometheus, get-prometheus-targets, check-istio-metrics,
  check-java-metrics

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
Initialize-Tk @{ Name = 'get-prometheus-metrics'; Purpose = 'List the names of the metrics Prometheus knows, optionally only those that match a pattern.'; Deps = '' } $TkHelp
Add-TkArg 'prometheus-url' 'value' '' 'url' 0 'Address of Prometheus if you forward its port yourself, for example http://localhost:9090 (default: through the API server)'
Add-TkArg 'match' 'value' '.' 'str' 0 'Regular expression the metric name must match, for example ^istio_'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('METRIC', 'grep', "$($Opt['match'])", 'fn', 'tk_prom_label_values', '__name__')
}

Start-Tk { Invoke-Main }
