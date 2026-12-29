# =============================================================================
# configure-retries.ps1 - Set the retry policy of a route (how often and when the proxy tries a failed request again).
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : .\configure-retries.ps1 --help   (or configure-retries.bat /?)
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
  configure-retries  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Set the retry policy of a route (how often and when the proxy tries a
  failed request again).

SIMPLE EXPLANATION
  Routing rules are like the signs above the aisles: they decide which
  department a customer is sent to. This script sets up the routing rules so
  the parts of the platform work together.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-retries.sh --name VALUE [OPTIONS]
  Windows       configure-retries.bat --name VALUE [OPTIONS]
  PowerShell    .\configure-retries.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the VirtualService

OPTIONAL ARGUMENTS
  --retry-attempts VALUE
                        Number of retries (0 switches retries off) [default:
                        2]
  --per-try-timeout VALUE
                        Time limit of each try [default: 2s]
  --retry-on VALUE      Conditions that trigger a retry (Envoy retry-on
                        values) [default:
                        connect-failure,refused-stream,unavailable,reset]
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
    ./configure-retries.sh --namespace demo --name java-api-server --retry-attempts 3 --per-try-timeout 2s --dry-run
    ./configure-retries.sh --namespace demo --name java-api-server --retry-attempts 0
  Windows
    configure-retries.bat --namespace demo --name java-api-server --retry-attempts 3 --per-try-timeout 2s --dry-run
    configure-retries.bat --namespace demo --name java-api-server --retry-attempts 0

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
  Retry only what is safe to repeat. The default conditions are connection
  problems, where the backend never saw the request; adding 5xx also repeats
  requests the backend may have half-finished.
  Retries multiply load on a struggling backend. Combine them with a circuit
  breaker (configure-circuit-breaker).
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
  configure-request-timeout, configure-circuit-breaker,
  describe-virtual-service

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
Initialize-Tk @{ Name = 'configure-retries'; Purpose = 'Set the retry policy of a route (how often and when the proxy tries a failed request again).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the VirtualService'
Add-TkArg 'retry-attempts' 'value' '2' 'int' 0 'Number of retries (0 switches retries off)'
Add-TkArg 'per-try-timeout' 'value' '2s' 'duration' 0 'Time limit of each try'
Add-TkArg 'retry-on' 'value' 'connect-failure,refused-stream,unavailable,reset' 'str' 0 'Conditions that trigger a retry (Envoy retry-on values)'
Add-TkArg 'route-index' 'value' '0' 'int' 0 'Which http route of the VirtualService (0 is the first)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_patch_retries = (@'
[{"op": "add", "path": "/spec/http/%{route-index}/retries", "value": {"attempts": %{retry-attempts|int}, "perTryTimeout": "%{per-try-timeout}", "retryOn": "%{retry-on}"}}]
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/patch.json", $Tpl_patch_retries)
    Invoke-TkMutate @("Set retries of route $($Opt['route-index']) of VirtualService $($Opt['name']): $($Opt['retry-attempts']) attempts, $($Opt['per-try-timeout']) each", 'patch', 'virtualservices.networking.istio.io', "$($Opt['name'])", '--type=json', "--patch-file=$(Get-TkVal 'TMP')/patch.json")
}

Start-Tk { Invoke-Main }
