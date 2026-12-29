# =============================================================================
# create-path-route.ps1 - Create or update a path-based route: one path prefix of a shared host goes to a Service.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : .\create-path-route.ps1 --help   (or create-path-route.bat /?)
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
  create-path-route  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Create or update a path-based route: one path prefix of a shared host goes
  to a Service.

SIMPLE EXPLANATION
  Path-based routing is one street address with several doors inside: /app,
  /api, /admin. Cheaper on names and certificates, but every shop must know
  which door it sits behind.

WHEN TO USE
  - You need a new routing rule.

USAGE
  Linux/macOS   ./create-path-route.sh --name VALUE --host VALUE --service VALUE [OPTIONS]
  Windows       create-path-route.bat --name VALUE --host VALUE --service VALUE [OPTIONS]
  PowerShell    .\create-path-route.ps1 --name VALUE --host VALUE --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the VirtualService
  --host VALUE          Host name the route answers for (repeatable)
  --service VALUE       Destination Service (a name in the namespace, or a
                        full name such as
                        keycloak.identity.svc.cluster.local)

OPTIONAL ARGUMENTS
  --port VALUE          Port of the destination Service [default: 8080]
  --gateway VALUE       Gateway to attach to, as NAMESPACE/NAME (default:
                        the shared gateway of the profile); 'mesh' for
                        traffic inside the mesh (repeatable)
  --path-prefix VALUE   Only requests whose path starts with this prefix
  --rewrite VALUE       Replace the matched prefix with this before calling
                        the Service (for example /)
  --request-timeout VALUE
                        Give up on a request after this long (for example
                        10s)
  --retry-attempts VALUE
                        Number of retries for failed requests
  --per-try-timeout VALUE
                        Time limit of each try (for example 2s)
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
    ./create-path-route.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --path-prefix /api --dry-run
    ./create-path-route.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --path-prefix /api --request-timeout 10s --retry-attempts 2 --per-try-timeout 3s
  Windows
    create-path-route.bat --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --path-prefix /api --dry-run
    create-path-route.bat --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --path-prefix /api --request-timeout 10s --retry-attempts 2 --per-try-timeout 3s

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get httproutes.gateway.networking.k8s.io --all-namespaces -o go-template=<fields>
  kubectl apply -f <generated manifest: VirtualService>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The application must either know its prefix (Spring Boot:
  server.servlet.context-path, Keycloak: http-relative-path) or the prefix
  must be removed with --rewrite /. Cookies and the OIDC redirect URI then
  include the path, and all applications on the host share one cookie scope.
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
  get-virtual-services, check-gateway-routes, test-gateway-route,
  delete-virtual-service, create-istio-gateway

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
Initialize-Tk @{ Name = 'create-path-route'; Purpose = 'Create or update a path-based route: one path prefix of a shared host goes to a Service.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the VirtualService'
Add-TkArg 'host' 'multi' '' 'host' 1 'Host name the route answers for (repeatable)'
Add-TkArg 'service' 'value' '' 'host' 1 'Destination Service (a name in the namespace, or a full name such as keycloak.identity.svc.cluster.local)'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Port of the destination Service'
Add-TkArg 'gateway' 'multi' '' 'str' 0 'Gateway to attach to, as NAMESPACE/NAME (default: the shared gateway of the profile); ''mesh'' for traffic inside the mesh'
Add-TkArg 'path-prefix' 'value' '' 'path-abs' 0 'Only requests whose path starts with this prefix'
Add-TkArg 'rewrite' 'value' '' 'path-abs' 0 'Replace the matched prefix with this before calling the Service (for example /)'
Add-TkArg 'request-timeout' 'value' '' 'duration' 0 'Give up on a request after this long (for example 10s)'
Add-TkArg 'retry-attempts' 'value' '' 'posint' 0 'Number of retries for failed requests'
Add-TkArg 'per-try-timeout' 'value' '' 'duration' 0 'Time limit of each try (for example 2s)'
Add-TkArg 'force' 'flag' '' '' 0 'Create the route even though the other routing API already serves this host'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_vs = (@'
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
    - name: primary
      match: #?path-prefix
        - uri: #?path-prefix
            prefix: %{path-prefix|q} #?path-prefix
      rewrite: #?rewrite
        uri: %{rewrite|q} #?rewrite
      route:
        - destination:
            host: %{service}
            port:
              number: %{port|int}
      timeout: %{request-timeout} #?request-timeout
      retries: #?retry-attempts
        attempts: %{retry-attempts|int} #?retry-attempts
        perTryTimeout: %{per-try-timeout} #?retry-attempts,per-try-timeout
        retryOn: connect-failure,refused-stream,unavailable,reset #?retry-attempts
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['gateway']) { $Opt['gateway'] = "$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')/$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAME')" }
    Invoke-TkRequire @('path-prefix')
    if (-not $Opt['force']) {
        foreach ($i in (Get-TkItems $Opt['host'])) {
            $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
            $Opt['hit'] = Get-TkValueTry @('grep', "^$($i)=", 'ctpl', '{{range .items}}{{$n := .metadata.name}}{{$ns := .metadata.namespace}}{{range .spec.hostnames}}{{.}}={{$ns}}/{{$n}}{{"\n"}}{{end}}{{end}}', 'httproutes.gateway.networking.k8s.io', '--all-namespaces')
            if ($Opt['hit']) {
                Invoke-TkFail @('17', "Host $($i) is already served by a Gateway API HTTPRoute ($($Opt['hit'])). Use one routing API per host, or pass --force.")
            }
        }
    }
    Invoke-TkApply @($Tpl_vs)
}

Start-Tk { Invoke-Main }
