# =============================================================================
# port-forward-service.ps1 - Open a temporary tunnel from a local port to a port of a Service.
#
# Category  : 10-services (Services)
# Operation : read-only
# Help      : .\port-forward-service.ps1 --help   (or port-forward-service.bat /?)
#
# Generated from registry/10-services.yaml by tools/generate.py.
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
  port-forward-service  (version 1.0.0, category 10-services)

PURPOSE
  Open a temporary tunnel from a local port to a port of a Service.

SIMPLE EXPLANATION
  A Service is like the phone number of a department: you call one number
  and whoever is on duty answers. This script opens a temporary tunnel from
  this computer to something inside the cluster.

WHEN TO USE
  - You need to reach an internal port without exposing it.

USAGE
  Linux/macOS   ./port-forward-service.sh --service VALUE --local-port VALUE --remote-port VALUE [OPTIONS]
  Windows       port-forward-service.bat --service VALUE --local-port VALUE --remote-port VALUE [OPTIONS]
  PowerShell    .\port-forward-service.ps1 --service VALUE --local-port VALUE --remote-port VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service name
  --local-port VALUE    Port on this computer
  --remote-port VALUE   Port in the cluster

OPTIONAL ARGUMENTS
  --address VALUE       Local address to listen on [default: 127.0.0.1]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./port-forward-service.sh --namespace demo --service grocery-api --local-port 8080 --remote-port 8080
  Windows
    port-forward-service.bat --namespace demo --service grocery-api --local-port 8080 --remote-port 8080

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl port-forward service/<service> <local-port>:<remote-port> --address=<address>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  kubectl picks ONE pod behind the Service and tunnels to it; there is no
  load balancing.
  The tunnel listens on 127.0.0.1 only unless you change --address, so the
  port is not exposed to your network.
  The tunnel bypasses Istio sidecars and NetworkPolicies: it does not prove
  that in-cluster traffic works.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  create pods/portforward
  get services, pods

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  port-forward-pod, check-http-endpoint, port-forward-grafana,
  port-forward-prometheus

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/services-networking/service/
  https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/
  https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
============================================================
'@
Initialize-Tk @{ Name = 'port-forward-service'; Purpose = 'Open a temporary tunnel from a local port to a port of a Service.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service name'
Add-TkArg 'local-port' 'value' '' 'port' 1 'Port on this computer'
Add-TkArg 'remote-port' 'value' '' 'port' 1 'Port in the cluster'
Add-TkArg 'address' 'value' '127.0.0.1' 'str' 0 'Local address to listen on'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkNote @("Forwarding $($Opt['address']):$($Opt['local-port']) -> service/$($Opt['service']):$($Opt['remote-port']). Press Ctrl+C to stop.")
    Invoke-TkKnstream @('port-forward', "service/$($Opt['service'])", "$($Opt['local-port']):$($Opt['remote-port'])", "--address=$($Opt['address'])")
}

Start-Tk { Invoke-Main } -Direct
