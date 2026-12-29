# =============================================================================
# get-prometheus-targets.ps1 - List what Prometheus scrapes - every target with its health and last error.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : .\get-prometheus-targets.ps1 --help   (or get-prometheus-targets.bat /?)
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
  get-prometheus-targets  (version 1.0.0, category 34-prometheus)

PURPOSE
  List what Prometheus scrapes - every target with its health and last
  error.

SIMPLE EXPLANATION
  A target is one shelf on the stock-taker's round. 'up' means the last
  visit worked; 'down' means the shelf could not be read, and its numbers
  are missing from the book since then.

WHEN TO USE
  - You want to see the current Prometheus metrics.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-prometheus-targets.sh [OPTIONS]
  Windows       get-prometheus-targets.bat [OPTIONS]
  PowerShell    .\get-prometheus-targets.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself, for example http://localhost:9090
                        (default: through the API server)
  --health VALUE        Show only targets in this state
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
    ./get-prometheus-targets.sh
    ./get-prometheus-targets.sh --health down
    ./get-prometheus-targets.sh --output json
  Windows
    get-prometheus-targets.bat
    get-prometheus-targets.bat --health down
    get-prometheus-targets.bat --output json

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
  POOL names the monitor that found the target: podMonitor/NAMESPACE/NAME/N
  or serviceMonitor/NAMESPACE/NAME/N.
  A pod you expect but do not see was never found: its labels, port name or
  annotations do not match any monitor (check-prometheus-scraping).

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
  check-prometheus-targets, check-prometheus-scraping, get-service-monitors,
  get-pod-monitors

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
Initialize-Tk @{ Name = 'get-prometheus-targets'; Purpose = 'List what Prometheus scrapes - every target with its health and last error.'; Deps = '' } $TkHelp
Add-TkArg 'prometheus-url' 'value' '' 'url' 0 'Address of Prometheus if you forward its port yourself, for example http://localhost:9090 (default: through the API server)'
Add-TkArg 'health' 'value' '' 'enum:up,down,unknown' 0 'Show only targets in this state'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('POOL,NAMESPACE,TARGET,HEALTH,LAST-ERROR', 'fn', 'tk_prom_targets', "$($Opt['health'])")
}

Start-Tk { Invoke-Main }
