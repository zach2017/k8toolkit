# =============================================================================
# configure-circuit-breaker.ps1 - Set a circuit breaker: small connection limits plus removal of failing pods (in the DestinationRule of that Service).
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : .\configure-circuit-breaker.ps1 --help   (or configure-circuit-breaker.bat /?)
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
  configure-circuit-breaker  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Set a circuit breaker: small connection limits plus removal of failing
  pods (in the DestinationRule of that Service).

SIMPLE EXPLANATION
  A circuit breaker works like the fuse at home: when too much goes wrong it
  cuts the line for a moment, so that one struggling department does not
  drag the whole store down with it.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-circuit-breaker.sh --name VALUE [OPTIONS]
  Windows       configure-circuit-breaker.bat --name VALUE [OPTIONS]
  PowerShell    .\configure-circuit-breaker.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the DestinationRule (usually the Service
                        name)

OPTIONAL ARGUMENTS
  --host VALUE          Service the rule applies to (default: the same as
                        --name; only used when the rule does not exist yet)
  --max-connections VALUE
                        Most TCP connections to the Service at once
                        [default: 10]
  --max-pending-requests VALUE
                        Most HTTP requests waiting for a connection
                        [default: 10]
  --consecutive-errors VALUE
                        Remove a pod after this many 5xx answers in a row
                        [default: 3]
  --ejection-time VALUE How long a removed pod stays out [default: 30s]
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
    ./configure-circuit-breaker.sh --namespace demo --name java-api-server --dry-run
    ./configure-circuit-breaker.sh --namespace demo --name java-api-server
  Windows
    configure-circuit-breaker.bat --namespace demo --name java-api-server --dry-run
    configure-circuit-breaker.bat --namespace demo --name java-api-server

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get destinationrules.networking.istio.io <name> -o name
  kubectl apply -f <generated manifest: DestinationRule>
  kubectl patch destinationrules.networking.istio.io <name> --type=merge
  --patch-file=<tmp>/patch.json (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The settings apply to every sidecar that CALLS the Service, each on its
  own: 10 connections per calling pod, not 10 in total.
  Requests refused by the limit get HTTP 503 with the flag UO in the
  caller's access log; removed pods show as ejected in get-istio-endpoints.
  Other settings of the DestinationRule (subsets, TLS mode) are kept: the
  change is merged in.
  A DestinationRule installed by Helm is reset by the next 'helm upgrade':
  put lasting settings into the values file.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list destinationrules
  get, create, patch destinationrule
  patch destinationrules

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
  get-destination-rules, create-destination-rule, configure-retries,
  get-istio-clusters, diagnose-503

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
Initialize-Tk @{ Name = 'configure-circuit-breaker'; Purpose = 'Set a circuit breaker: small connection limits plus removal of failing pods (in the DestinationRule of that Service).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the DestinationRule (usually the Service name)'
Add-TkArg 'host' 'value' '' 'host' 0 'Service the rule applies to (default: the same as --name; only used when the rule does not exist yet)'
Add-TkArg 'max-connections' 'value' '10' 'posint' 0 'Most TCP connections to the Service at once'
Add-TkArg 'max-pending-requests' 'value' '10' 'posint' 0 'Most HTTP requests waiting for a connection'
Add-TkArg 'consecutive-errors' 'value' '3' 'posint' 0 'Remove a pod after this many 5xx answers in a row'
Add-TkArg 'ejection-time' 'value' '30s' 'duration' 0 'How long a removed pod stays out'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_dr_min = (@'
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  host: %{host}
'@) -replace "`r", ''

$Tpl_patch_breaker = (@'
{"spec": {"trafficPolicy": {"connectionPool": {"tcp": {"maxConnections": %{max-connections|int}}, "http": {"http1MaxPendingRequests": %{max-pending-requests|int}, "maxRequestsPerConnection": 1}}, "outlierDetection": {"consecutive5xxErrors": %{consecutive-errors|int}, "interval": "10s", "baseEjectionTime": "%{ejection-time}", "maxEjectionPercent": 100}}}}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['host']) { $Opt['host'] = "$($Opt['name'])" }
    $Opt['fresh'] = ''
    if (-not (Test-TkOk @('kn', 'get', 'destinationrules.networking.istio.io', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkNote @("DestinationRule $($Opt['name']) does not exist yet; creating it for host $($Opt['host']).")
        Invoke-TkApply @($Tpl_dr_min)
        $Opt['fresh'] = 'true'
    }
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/patch.json", $Tpl_patch_breaker)
    if (($Opt['dry-run']) -and ($Opt['fresh'])) {
        Invoke-TkNote @('PREVIEW: the policy would then be merged into the new rule. The API server cannot check that step now, because the rule does not exist yet.')
    } else {
        Invoke-TkMutate @("Set circuit breaker of DestinationRule $($Opt['name']): $($Opt['max-connections']) connections, eject after $($Opt['consecutive-errors']) errors", 'patch', 'destinationrules.networking.istio.io', "$($Opt['name'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/patch.json")
    }
}

Start-Tk { Invoke-Main }
