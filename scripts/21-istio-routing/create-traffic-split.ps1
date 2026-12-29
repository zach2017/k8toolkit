# =============================================================================
# create-traffic-split.ps1 - Create or update a route that divides traffic for a host between two Services by weight.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : .\create-traffic-split.ps1 --help   (or create-traffic-split.bat /?)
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
  create-traffic-split  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Create or update a route that divides traffic for a host between two
  Services by weight.

SIMPLE EXPLANATION
  A traffic split is a doorman who sends nine of ten visitors to the old
  counter and one to the new one. The split is by request, so one visitor
  may see both.

WHEN TO USE
  - You need a new routing rule.

USAGE
  Linux/macOS   ./create-traffic-split.sh --name VALUE --host VALUE --service-a VALUE --service-b VALUE [OPTIONS]
  Windows       create-traffic-split.bat --name VALUE --host VALUE --service-a VALUE --service-b VALUE [OPTIONS]
  PowerShell    .\create-traffic-split.ps1 --name VALUE --host VALUE --service-a VALUE --service-b VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the VirtualService
  --host VALUE          Host name the route answers for (repeatable)
  --service-a VALUE     First Service
  --service-b VALUE     Second Service

OPTIONAL ARGUMENTS
  --gateway VALUE       Gateway to attach to, as NAMESPACE/NAME (default:
                        the shared gateway of the profile); 'mesh' for
                        traffic inside the mesh (repeatable)
  --weight-a VALUE      Percent of requests for the first Service (0-100);
                        the second gets the rest [default: 50]
  --port VALUE          Port of the destination Service [default: 8080]
  --force               Create the route even though the other routing API
                        already serves this host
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
    ./create-traffic-split.sh --namespace demo --name shop-split --host shop.demo.local --service-a shop-v1 --service-b shop-v2 --weight-a 90 --dry-run
    ./create-traffic-split.sh --namespace demo --name shop-split --host shop.demo.local --service-a shop-v1 --service-b shop-v2 --weight-a 50
  Windows
    create-traffic-split.bat --namespace demo --name shop-split --host shop.demo.local --service-a shop-v1 --service-b shop-v2 --weight-a 90 --dry-run
    create-traffic-split.bat --namespace demo --name shop-split --host shop.demo.local --service-a shop-v1 --service-b shop-v2 --weight-a 50

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: VirtualService>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Weights are percentages of REQUESTS, not of users. For 'the same user
  always sees the same version' use consistent-hash load balancing in a
  DestinationRule.
  Keep ONE VirtualService per host on a gateway. Several are merged by
  Istio, and overlapping matches then apply in an order you cannot predict
  (check-route-conflicts).
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.
  Running it again with the same name updates the object (kubectl apply).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch virtualservice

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
  create-canary-route, create-blue-green-route, get-virtual-services,
  test-gateway-route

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
Initialize-Tk @{ Name = 'create-traffic-split'; Purpose = 'Create or update a route that divides traffic for a host between two Services by weight.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the VirtualService'
Add-TkArg 'host' 'multi' '' 'host' 1 'Host name the route answers for (repeatable)'
Add-TkArg 'gateway' 'multi' '' 'str' 0 'Gateway to attach to, as NAMESPACE/NAME (default: the shared gateway of the profile); ''mesh'' for traffic inside the mesh'
Add-TkArg 'service-a' 'value' '' 'host' 1 'First Service'
Add-TkArg 'service-b' 'value' '' 'host' 1 'Second Service'
Add-TkArg 'weight-a' 'value' '50' 'int' 0 'Percent of requests for the first Service (0-100); the second gets the rest'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Port of the destination Service'
Add-TkArg 'force' 'flag' '' '' 0 'Create the route even though the other routing API already serves this host'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_vs_split = (@'
apiVersion: networking.istio.io/v1
kind: VirtualService
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  hosts:
    - %{item|q} #*host
  gateways:
    - %{item|q} #*gateway
  http:
    - name: split
      route:
        - destination:
            host: %{service-a}
            subset: %{subset-a} #?subset-a
            port:
              number: %{port|int}
          weight: %{weight-a|int}
        - destination:
            host: %{service-b}
            subset: %{subset-b} #?subset-b
            port:
              number: %{port|int}
          weight: %{weight-b|int}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['gateway']) { $Opt['gateway'] = "$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')/$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAME')" }
    $Opt['weight-b'] = '0'
    if ([int]$global:TkOpt['weight-a'] -lt 0 -or [int]$global:TkOpt['weight-a'] -gt 100) { Stop-Tk 2 '--weight-a must be between 0 and 100.' }; $global:TkOpt['weight-b'] = [string](100 - [int]$global:TkOpt['weight-a'])
    $Opt['subset-a'] = ''
    $Opt['subset-b'] = ''
    Invoke-TkNote @("Traffic split for $($Opt['name']): $($Opt['service-a']) $($Opt['weight-a'])% / $($Opt['service-b']) $($Opt['weight-b'])%")
    Invoke-TkApply @($Tpl_vs_split)
}

Start-Tk { Invoke-Main }
