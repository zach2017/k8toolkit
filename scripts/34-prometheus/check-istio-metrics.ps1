# =============================================================================
# check-istio-metrics.ps1 - Check that Istio's traffic and control plane metrics arrive in Prometheus, and show mTLS share and error rate.
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : read-only
# Help      : .\check-istio-metrics.ps1 --help   (or check-istio-metrics.bat /?)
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
  check-istio-metrics  (version 1.0.0, category 34-prometheus)

PURPOSE
  Check that Istio's traffic and control plane metrics arrive in Prometheus,
  and show mTLS share and error rate.

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  inspects the Prometheus metrics and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-istio-metrics.sh [OPTIONS]
  Windows       check-istio-metrics.bat [OPTIONS]
  PowerShell    .\check-istio-metrics.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --prometheus-url VALUE
                        Address of Prometheus if you forward its port
                        yourself, for example http://localhost:9090
                        (default: through the API server)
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
    ./check-istio-metrics.sh
    ./check-istio-metrics.sh --output markdown
  Windows
    check-istio-metrics.bat
    check-istio-metrics.bat --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  connection_security_policy is reported by the RECEIVING sidecar
  (reporter=destination). 'mutual_tls' proves that the request arrived with
  mutual TLS; an HTTP 200 alone proves nothing about encryption.
  The traffic checks are only meaningful when the first check passed and
  requests were sent in the last five minutes.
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
  check-prometheus-targets, verify-mtls, get-mtls-status, get-istio-errors,
  query-prometheus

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
Initialize-Tk @{ Name = 'check-istio-metrics'; Purpose = 'Check that Istio''s traffic and control plane metrics arrive in Prometheus, and show mTLS share and error rate.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'prometheus-url' 'value' '' 'url' 0 'Address of Prometheus if you forward its port yourself, for example http://localhost:9090 (default: through the API server)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Istio metrics check')
    Invoke-TkCheck @('Prometheus answers', 'ok', '', '15', 'Prometheus did not answer.', 'get-prometheus-status', 'fn', 'tk_prom_ready')
    Invoke-TkCheck @('Request metrics exist (istio_requests_total)', 'nonempty', '', '6', 'No Istio request metrics. Either no sidecar is scraped, or no request has passed through the mesh yet.', 'check-prometheus-targets verify-sidecars test-gateway-route', 'fn', 'tk_prom_value', 'count(istio_requests_total)')
    Invoke-TkWcheck @('Latency metrics exist (istio_request_duration_milliseconds_bucket)', 'nonempty', '', '20', 'No latency histogram.', 'check-prometheus-targets', 'fn', 'tk_prom_value', 'count(istio_request_duration_milliseconds_bucket)')
    Invoke-TkWcheck @('Control plane metrics exist (pilot_xds)', 'nonempty', '', '20', 'No istiod metrics: the control plane is not scraped.', 'install-monitoring-config verify-istiod', 'fn', 'tk_prom_value', 'count(pilot_xds)')
    Invoke-TkEvidence @('Requests per second by security policy (mutual_tls = encrypted and authenticated, none = plain text)', 'fn', 'tk_prom', 'sum by (connection_security_policy) (rate(istio_requests_total{reporter="destination"}[5m]))')
    Invoke-TkWcheck @('No plain-text traffic was received by a sidecar in the last 5 minutes', 'empty', '', '20', 'Some requests reached a sidecar without mutual TLS (from pods outside the mesh, or the mode is PERMISSIVE).', 'get-mtls-status verify-mtls', 'fn', 'tk_prom', 'sum by (destination_workload, destination_workload_namespace) (rate(istio_requests_total{reporter="destination",connection_security_policy="none"}[5m])) > 0')
    Invoke-TkEvidence @('Requests per second by destination and response code', 'fn', 'tk_prom', 'sum by (destination_workload, response_code) (rate(istio_requests_total{reporter="destination"}[5m]))')
    Invoke-TkWcheck @('No destination answered with 5xx in the last 5 minutes', 'empty', '', '20', 'Server errors seen by the mesh.', 'get-istio-errors diagnose-503', 'fn', 'tk_prom', 'sum by (destination_workload, response_code) (rate(istio_requests_total{reporter="destination",response_code=~"5.."}[5m])) > 0')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
