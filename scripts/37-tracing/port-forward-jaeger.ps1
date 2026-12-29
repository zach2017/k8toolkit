# =============================================================================
# port-forward-jaeger.ps1 - Forward a local port to the Jaeger user interface (for your eyes only).
#
# Category  : 37-tracing (Distributed tracing (Jaeger and OpenTelemetry))
# Operation : local (no cluster change)
# Help      : .\port-forward-jaeger.ps1 --help   (or port-forward-jaeger.bat /?)
#
# Generated from registry/37-tracing.yaml by tools/generate.py.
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
  port-forward-jaeger  (version 1.0.0, category 37-tracing)

PURPOSE
  Forward a local port to the Jaeger user interface (for your eyes only).

SIMPLE EXPLANATION
  Tracing is like following one customer's receipt through the store:
  entrance, bakery, till - with the time spent at each stop. This script
  opens a temporary tunnel from this computer to something inside the
  cluster.

WHEN TO USE
  - You need to reach an internal port without exposing it.

USAGE
  Linux/macOS   ./port-forward-jaeger.sh [OPTIONS]
  Windows       port-forward-jaeger.bat [OPTIONS]
  PowerShell    .\port-forward-jaeger.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --local-port VALUE    Port on this computer [default: 16686]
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
    ./port-forward-jaeger.sh
    ./port-forward-jaeger.sh --local-port 26686
  Windows
    port-forward-jaeger.bat
    port-forward-jaeger.bat --local-port 26686

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get deployments --selector=app.kubernetes.io/name=jaeger -o name
  kubectl port-forward --namespace=<ns> --address=<address> <dep> <local-port>:16686

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Traces can contain addresses, user names and other request details. Treat
  the user interface as internal.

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
  get-jaeger-status, check-distributed-tracing, port-forward-kiali,
  port-forward-grafana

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
  docs/29-Kiali-and-Tracing.md
  https://www.jaegertracing.io/docs/latest/
  https://opentelemetry.io/docs/platforms/kubernetes/operator/automatic/
  https://istio.io/latest/docs/tasks/observability/distributed-tracing/opentelemetry/
  https://www.w3.org/TR/trace-context/
============================================================
'@
Initialize-Tk @{ Name = 'port-forward-jaeger'; Purpose = 'Forward a local port to the Jaeger user interface (for your eyes only).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'local-port' 'value' '16686' 'port' 0 'Port on this computer'
Add-TkArg 'address' 'value' '127.0.0.1' 'str' 0 'Local address to listen on'
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['dep'] = Get-TkValueTry @('first', '1', 'kn', 'get', 'deployments', '--selector=app.kubernetes.io/name=jaeger', '-o', 'name')
    if (-not $Opt['dep']) {
        Invoke-TkFail @('6', "No Jaeger Deployment (label app.kubernetes.io/name=jaeger) in namespace $(Get-TkVal 'NS'). Is Jaeger installed? See get-jaeger-status.")
    }
    if ("$($Opt['address'])" -ceq '0.0.0.0') {
        Invoke-TkWarn @('Listening on 0.0.0.0 opens Jaeger to every computer on your network. It has no sign-in: anyone can read every trace.')
    }
    Invoke-TkNote @("Forwarding http://localhost:$($Opt['local-port']) to $($Opt['dep']) port 16686 in namespace $(Get-TkVal 'NS'). Stop with Ctrl+C.")
    Invoke-TkNote @('In the user interface choose a Service (for example java-api-server or istio-ingressgateway.istio-ingress) and press ''Find Traces''.')
    Invoke-TkKstream @('port-forward', "--namespace=$(Get-TkVal 'NS')", "--address=$($Opt['address'])", "$($Opt['dep'])", "$($Opt['local-port']):16686")
}

Start-Tk { Invoke-Main } -Direct
