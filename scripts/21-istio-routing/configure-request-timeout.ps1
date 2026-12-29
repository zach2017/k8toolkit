# =============================================================================
# configure-request-timeout.ps1 - Set the request timeout of a route (how long the proxy waits for the backend before answering 504).
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : .\configure-request-timeout.ps1 --help   (or configure-request-timeout.bat /?)
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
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
  configure-request-timeout  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Set the request timeout of a route (how long the proxy waits for the
  backend before answering 504).

SIMPLE EXPLANATION
  The timeout is how long the doorman waits at a counter before telling the
  visitor 'nobody answered'. Too short and slow answers are cut off (504);
  too long and visitors queue up.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-request-timeout.sh --name VALUE --request-timeout VALUE [OPTIONS]
  Windows       configure-request-timeout.bat --name VALUE --request-timeout VALUE [OPTIONS]
  PowerShell    .\configure-request-timeout.ps1 --name VALUE --request-timeout VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the VirtualService
  --request-timeout VALUE
                        New timeout, for example 10s

OPTIONAL ARGUMENTS
  --route-index VALUE   Which http route of the VirtualService (0 is the
                        first) [default: 0]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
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
    ./configure-request-timeout.sh --namespace demo --name java-api-server --request-timeout 10s --dry-run
    ./configure-request-timeout.sh --namespace demo --name java-api-server --request-timeout 10s
  Windows
    configure-request-timeout.bat --namespace demo --name java-api-server --request-timeout 10s --dry-run
    configure-request-timeout.bat --namespace demo --name java-api-server --request-timeout 10s

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl patch virtualservices.networking.istio.io <name> --type=json --patch-file=<tmp>/patch.json
  (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  A request that exceeds the timeout is answered with HTTP 504 and the
  response flag UT in the access log.
  With retries, the timeout covers ALL tries together; set --per-try-timeout
  in configure-retries to bound each try.
  A VirtualService installed by Helm is reset by the next 'helm upgrade':
  put lasting settings into the values file.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  patch virtualservices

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  configure-retries, describe-virtual-service, diagnose-504,
  get-virtual-services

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
  docs/16-Istio-Routing.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/reference/config/networking/destination-rule/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/
============================================================
'@
Initialize-Tk @{ Name = 'configure-request-timeout'; Purpose = 'Set the request timeout of a route (how long the proxy waits for the backend before answering 504).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the VirtualService'
Add-TkArg 'request-timeout' 'value' '' 'duration' 1 'New timeout, for example 10s'
Add-TkArg 'route-index' 'value' '0' 'int' 0 'Which http route of the VirtualService (0 is the first)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_patch_timeout = (@'
[{"op": "add", "path": "/spec/http/%{route-index}/timeout", "value": "%{request-timeout}"}]
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/patch.json", $Tpl_patch_timeout)
    Invoke-TkMutate @("Set the timeout of route $($Opt['route-index']) of VirtualService $($Opt['name']) to $($Opt['request-timeout'])", 'patch', 'virtualservices.networking.istio.io', "$($Opt['name'])", '--type=json', "--patch-file=$(Get-TkVal 'TMP')/patch.json")
}

Start-Tk { Invoke-Main }
