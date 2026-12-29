# =============================================================================
# port-forward-grafana.ps1 - Forward a local port to Grafana (for your eyes only) and say how to sign in.
#
# Category  : 35-grafana (Grafana dashboards)
# Operation : local (no cluster change)
# Help      : .\port-forward-grafana.ps1 --help   (or port-forward-grafana.bat /?)
#
# Generated from registry/35-grafana.yaml by tools/generate.py.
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
  port-forward-grafana  (version 1.0.0, category 35-grafana)

PURPOSE
  Forward a local port to Grafana (for your eyes only) and say how to sign
  in.

SIMPLE EXPLANATION
  Grafana is like the manager's dashboard on the office wall: charts drawn
  from the activity records. This script opens a temporary tunnel from this
  computer to something inside the cluster.

WHEN TO USE
  - You need to reach an internal port without exposing it.

USAGE
  Linux/macOS   ./port-forward-grafana.sh [OPTIONS]
  Windows       port-forward-grafana.bat [OPTIONS]
  PowerShell    .\port-forward-grafana.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --local-port VALUE    Port on this computer [default: 3000]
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
    ./port-forward-grafana.sh
    ./port-forward-grafana.sh --local-port 13000
  Windows
    port-forward-grafana.bat
    port-forward-grafana.bat --local-port 13000

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get services --selector=app.kubernetes.io/name=grafana -o name
  kubectl get services --selector=app.kubernetes.io/name=grafana -o go-template=<fields>
  kubectl port-forward --namespace=<ns> --address=<address> <svc> <local-port>:<port>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The forward is plain HTTP on your own computer. Do not use it over a
  network.
  To publish Grafana for a team, route it through the Istio gateway with TLS
  and sign-in (docs/28-Grafana-Dashboards.md); never with a public
  LoadBalancer.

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
  get-grafana-status, port-forward-prometheus, port-forward-kiali,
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
  docs/28-Grafana-Dashboards.md
  https://grafana.com/docs/grafana/latest/administration/provisioning/
  https://github.com/grafana-community/helm-charts/tree/main/charts/grafana
  https://grafana.com/docs/grafana/latest/dashboards/
============================================================
'@
Initialize-Tk @{ Name = 'port-forward-grafana'; Purpose = 'Forward a local port to Grafana (for your eyes only) and say how to sign in.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'local-port' 'value' '3000' 'port' 0 'Port on this computer'
Add-TkArg 'address' 'value' '127.0.0.1' 'str' 0 'Local address to listen on'
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['svc'] = Get-TkValueTry @('first', '1', 'kn', 'get', 'services', '--selector=app.kubernetes.io/name=grafana', '-o', 'name')
    if (-not $Opt['svc']) {
        Invoke-TkFail @('6', "No Grafana Service (label app.kubernetes.io/name=grafana) in namespace $(Get-TkVal 'NS'). Is Grafana installed? See get-grafana-status.")
    }
    $Opt['port'] = Get-TkValue @('first', '1', 'tpl', '{{range .items}}{{range .spec.ports}}{{.port}}{{"\n"}}{{end}}{{end}}', 'services', '--selector=app.kubernetes.io/name=grafana')
    if ("$($Opt['address'])" -ceq '0.0.0.0') {
        Invoke-TkWarn @('Listening on 0.0.0.0 opens Grafana''s sign-in page to every computer on your network, without TLS.')
    }
    Invoke-TkNote @("Forwarding http://localhost:$($Opt['local-port']) to $($Opt['svc']) in namespace $(Get-TkVal 'NS'). Stop with Ctrl+C.")
    Invoke-TkNote @('Sign in as the user in Secret grafana-admin (key admin-user). Read the password yourself, on purpose:')
    Invoke-TkNote @("  kubectl get secret grafana-admin --namespace $(Get-TkVal 'NS') -o jsonpath={.data.admin-password} | base64 --decode")
    Invoke-TkKstream @('port-forward', "--namespace=$(Get-TkVal 'NS')", "--address=$($Opt['address'])", "$($Opt['svc'])", "$($Opt['local-port']):$($Opt['port'])")
}

Start-Tk { Invoke-Main } -Direct
