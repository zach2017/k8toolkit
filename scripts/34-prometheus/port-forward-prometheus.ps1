# =============================================================================
# port-forward-prometheus.ps1 - Forward a local port to the Prometheus user interface (for your eyes only).
#
# Category  : 34-prometheus (Prometheus monitoring)
# Operation : local (no cluster change)
# Help      : .\port-forward-prometheus.ps1 --help   (or port-forward-prometheus.bat /?)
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
  port-forward-prometheus  (version 1.0.0, category 34-prometheus)

PURPOSE
  Forward a local port to the Prometheus user interface (for your eyes
  only).

SIMPLE EXPLANATION
  Prometheus is like the store's activity records: every few seconds it
  writes down numbers such as queue length and sales per till. This script
  opens a temporary tunnel from this computer to something inside the
  cluster.

WHEN TO USE
  - You need to reach an internal port without exposing it.

USAGE
  Linux/macOS   ./port-forward-prometheus.sh [OPTIONS]
  Windows       port-forward-prometheus.bat [OPTIONS]
  PowerShell    .\port-forward-prometheus.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --local-port VALUE    Port on this computer [default: 9090]
  --address VALUE       Local address to listen on [default: 127.0.0.1]
  --namespace VALUE     Namespace of the component (default: profile value
                        MONITORING_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./port-forward-prometheus.sh
    ./port-forward-prometheus.sh --local-port 19090
  Windows
    port-forward-prometheus.bat
    port-forward-prometheus.bat --local-port 19090

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl port-forward --namespace=<ns> --address=<address> service/prometheus-operated
  <local-port>:9090

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Prometheus has no login of its own. Keep the forward on 127.0.0.1 and
  never publish Prometheus through a gateway without authentication.
  The forward ends when you press Ctrl+C or the pod restarts.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  create pods/portforward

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
  get-prometheus-status, query-prometheus, port-forward-grafana,
  port-forward-service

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
Initialize-Tk @{ Name = 'port-forward-prometheus'; Purpose = 'Forward a local port to the Prometheus user interface (for your eyes only).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'local-port' 'value' '9090' 'port' 0 'Port on this computer'
Add-TkArg 'address' 'value' '127.0.0.1' 'str' 0 'Local address to listen on'
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['address'])" -ceq '0.0.0.0') {
        Invoke-TkWarn @('Listening on 0.0.0.0 opens Prometheus to every computer on your network. It has no sign-in: anyone can read every metric.')
    }
    Invoke-TkNote @("Forwarding http://localhost:$($Opt['local-port']) to service/prometheus-operated:9090 in namespace $(Get-TkVal 'NS'). Stop with Ctrl+C.")
    Invoke-TkNote @("Other scripts can use it: --prometheus-url http://localhost:$($Opt['local-port'])")
    Invoke-TkKstream @('port-forward', "--namespace=$(Get-TkVal 'NS')", "--address=$($Opt['address'])", 'service/prometheus-operated', "$($Opt['local-port']):9090")
}

Start-Tk { Invoke-Main } -Direct
