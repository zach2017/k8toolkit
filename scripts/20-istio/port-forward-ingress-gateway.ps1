# =============================================================================
# port-forward-ingress-gateway.ps1 - Forward local ports to the ingress gateway so that the demo host names work on a computer without a load balancer.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : local (no cluster change)
# Help      : .\port-forward-ingress-gateway.ps1 --help   (or port-forward-ingress-gateway.bat /?)
#
# Generated from registry/20-istio.yaml by tools/generate.py.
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
  port-forward-ingress-gateway  (version 1.0.0, category 20-istio)

PURPOSE
  Forward local ports to the ingress gateway so that the demo host names
  work on a computer without a load balancer.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script opens a temporary tunnel from this computer to something inside the
  cluster.

WHEN TO USE
  - You need to reach an internal port without exposing it.

USAGE
  Linux/macOS   ./port-forward-ingress-gateway.sh [OPTIONS]
  Windows       port-forward-ingress-gateway.bat [OPTIONS]
  PowerShell    .\port-forward-ingress-gateway.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --http-port VALUE     Local port for HTTP [default: 8080]
  --https-port VALUE    Local port for HTTPS [default: 8443]
  --address VALUE       Local address to listen on (keep 127.0.0.1 unless
                        you mean to share it) [default: 127.0.0.1]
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
    ./port-forward-ingress-gateway.sh
    ./port-forward-ingress-gateway.sh --https-port 9443 --http-port 9080
  Windows
    port-forward-ingress-gateway.bat
    port-forward-ingress-gateway.bat --https-port 9443 --http-port 9080

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get services --namespace=<istio_gateway_namespace> --selector=<istio_gateway_selector> -o
  go-template=<fields>
  kubectl port-forward --namespace=<istio_gateway_namespace> --address=<address> service/<svc>
  <http-port>:80 <https-port>:443

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A port-forward is a debugging aid for one person. It ends when the script
  stops or the gateway pod restarts.
  Ports below 1024 (80, 443) need administrator rights on most systems; that
  is why the defaults are 8080 and 8443.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list services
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
  get-ingress-gateway-status, configure-demo-hosts, test-gateway-route,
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
  docs/15-Istio-Installation.md
  https://istio.io/latest/docs/setup/install/helm/
  https://istio.io/latest/docs/setup/upgrade/helm/
  https://istio.io/latest/docs/releases/supported-releases/
  https://learn.microsoft.com/azure/aks/istio-about
============================================================
'@
Initialize-Tk @{ Name = 'port-forward-ingress-gateway'; Purpose = 'Forward local ports to the ingress gateway so that the demo host names work on a computer without a load balancer.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'http-port' 'value' '8080' 'port' 0 'Local port for HTTP'
Add-TkArg 'https-port' 'value' '8443' 'port' 0 'Local port for HTTPS'
Add-TkArg 'address' 'value' '127.0.0.1' 'str' 0 'Local address to listen on (keep 127.0.0.1 unless you mean to share it)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['svc'] = Get-TkValue @('ctpl', '{{range $i, $e := .items}}{{if eq $i 0}}{{$e.metadata.name}}{{end}}{{end}}', 'services', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')")
    if (-not $Opt['svc']) {
        Invoke-TkFail @('6', "No ingress gateway Service was found in namespace $(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE'). Run install-istio-gateway or check your profile.")
    }
    if ("$($Opt['address'])" -ceq '0.0.0.0') {
        Invoke-TkWarn @('Listening on 0.0.0.0 opens the gateway to every computer on your network.')
    }
    Invoke-TkNote @("Forwarding http://localhost:$($Opt['http-port']) and https://localhost:$($Opt['https-port']) to service/$($Opt['svc']). Stop with Ctrl+C.")
    Invoke-TkNote @("Host names must still point here: add them to your hosts file (configure-demo-hosts) and use the port, e.g. https://app.demo.local:$($Opt['https-port'])/")
    Invoke-TkKstream @('port-forward', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--address=$($Opt['address'])", "service/$($Opt['svc'])", "$($Opt['http-port']):80", "$($Opt['https-port']):443")
}

Start-Tk { Invoke-Main } -Direct
