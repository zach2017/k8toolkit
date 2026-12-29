# =============================================================================
# configure-gateway-authentication.ps1 - Protect one host at the gateway - every browser request must be signed in through OAuth2 Proxy (Option B, step 3).
#
# Category  : 31-sso (Single Sign-On)
# Operation : CHANGE (modifies resources)
# Help      : .\configure-gateway-authentication.ps1 --help   (or configure-gateway-authentication.bat /?)
#
# Generated from registry/31-sso.yaml by tools/generate.py.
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
  configure-gateway-authentication  (version 1.0.0, category 31-sso)

PURPOSE
  Protect one host at the gateway - every browser request must be signed in
  through OAuth2 Proxy (Option B, step 3).

SIMPLE EXPLANATION
  A guard is posted at one door of the building. From now on everybody who
  wants through that door is asked for a pass; people without one are walked
  to the front office and come back with a pass. The other doors stay as
  they were.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-gateway-authentication.sh --host VALUE --service VALUE [OPTIONS]
  Windows       configure-gateway-authentication.bat --host VALUE --service VALUE [OPTIONS]
  PowerShell    .\configure-gateway-authentication.ps1 --host VALUE --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --host VALUE          Public host name to protect, for example
                        kiali.demo.local
  --service VALUE       Service that serves the host

OPTIONAL ARGUMENTS
  --service-namespace VALUE
                        Namespace of that Service (default:
                        MONITORING_NAMESPACE)
  --port VALUE          Port of that Service [default: 80]
  --public-path VALUE   Path that stays public without sign-in; a trailing *
                        matches a prefix (repeatable)
  --name VALUE          Name of the policy and the route (default:
                        sign-in-HOST with dots replaced)
  --provider VALUE      External authorizer in the mesh configuration
                        [default: oauth2-proxy]
  --gateway-label VALUE Label of the gateway pods (default:
                        ISTIO_GATEWAY_SELECTOR) (repeatable)
  --replace-route       Replace an existing route of this host instead of
                        stopping
  --namespace VALUE     Namespace of the component (default: profile value
                        ISTIO_GATEWAY_NAMESPACE)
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
    ./configure-gateway-authentication.sh --host kiali.demo.local --service kiali --service-namespace istio-system --port 20001 --dry-run
    ./configure-gateway-authentication.sh --host kiali.demo.local --service kiali --service-namespace istio-system --port 20001
    ./configure-gateway-authentication.sh --host grafana.demo.local --service monitoring-grafana --public-path /api/health
  Windows
    configure-gateway-authentication.bat --host kiali.demo.local --service kiali --service-namespace istio-system --port 20001 --dry-run
    configure-gateway-authentication.bat --host kiali.demo.local --service kiali --service-namespace istio-system --port 20001
    configure-gateway-authentication.bat --host grafana.demo.local --service monitoring-grafana --public-path /api/health

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get configmap istio --namespace=<istio_namespace> -o go-template=<fields>
  kubectl get deployment oauth2-proxy --namespace=<keycloak_namespace> -o name
  kubectl get service <service> --namespace=<service-namespace> -o name
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl apply -f <generated manifest: VirtualService>
  kubectl apply -f <generated manifest: AuthorizationPolicy>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None for other hosts. Visitors of the protected host
  are sent to the sign-in page at their next request..
  Administrator permissions: not required.
  Two objects are created in the gateway namespace: a VirtualService with
  the sign-in route (/oauth2/) BEFORE the application route, and an
  AuthorizationPolicy with action CUSTOM for this host.
  Use it for browser applications WITHOUT their own login (dashboards).
  java-web-client and java-admin sign users in themselves (Option A);
  protecting them here too would ask twice.
  Never put an API behind it: APIs must answer 401 or 403, not a redirect to
  an HTML page. APIs use tokens (configure-oidc-resource-server).
  Health checks never pass the gateway, so they are not affected. List
  public paths with --public-path; /oauth2/* is always public (sign-in and
  callback).
  The script stops when another route serves the same host: competing routes
  give unpredictable results.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  get, list service
  get, create, patch virtualservice
  get, create, patch authorizationpolicy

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
  install-oauth2-proxy, configure-external-authorization,
  get-oauth2-proxy-status, test-protected-page, get-authorization-policies,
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
  docs/22-Single-Sign-On.md
  https://www.keycloak.org/securing-apps/oidc-layers
  https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html
  https://istio.io/latest/docs/tasks/security/authorization/authz-custom/
  https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview
============================================================
'@
Initialize-Tk @{ Name = 'configure-gateway-authentication'; Purpose = 'Protect one host at the gateway - every browser request must be signed in through OAuth2 Proxy (Option B, step 3).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'host' 'value' '' 'host' 1 'Public host name to protect, for example kiali.demo.local'
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service that serves the host'
Add-TkArg 'service-namespace' 'value' '' 'label' 0 'Namespace of that Service (default: MONITORING_NAMESPACE)'
Add-TkArg 'port' 'value' '80' 'port' 0 'Port of that Service'
Add-TkArg 'public-path' 'multi' '' 'str' 0 'Path that stays public without sign-in; a trailing * matches a prefix (repeatable)'
Add-TkArg 'name' 'value' '' 'k8sname' 0 'Name of the policy and the route (default: sign-in-HOST with dots replaced)'
Add-TkArg 'provider' 'value' 'oauth2-proxy' 'name' 0 'External authorizer in the mesh configuration'
Add-TkArg 'gateway-label' 'multi' '' 'kv' 0 'Label of the gateway pods (default: ISTIO_GATEWAY_SELECTOR)'
Add-TkArg 'replace-route' 'flag' '' '' 0 'Replace an existing route of this host instead of stopping'
Add-TkArg 'namespace' 'value' '@CFG:ISTIO_GATEWAY_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value ISTIO_GATEWAY_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_vs_auth = (@'
apiVersion: networking.istio.io/v1
kind: VirtualService
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  hosts:
    - %{host|q}
  gateways:
    - %{CFG.ISTIO_GATEWAY_NAMESPACE}/%{CFG.ISTIO_GATEWAY_NAME}
  http:
    # Sign-in, callback and sign-out pages of OAuth2 Proxy. Must come first.
    - name: sign-in
      match:
        - uri:
            prefix: /oauth2/
      route:
        - destination:
            host: oauth2-proxy.%{CFG.KEYCLOAK_NAMESPACE}.svc.%{DOMAIN}
            port:
              number: 80
    - name: application
      route:
        - destination:
            host: %{service}.%{service-namespace}.svc.%{DOMAIN}
            port:
              number: %{port|int}
'@) -replace "`r", ''

$Tpl_authz_custom = (@'
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector:
    matchLabels:
      %{k}: %{v|q} #*gateway-label
  # CUSTOM = "ask the external authorizer first". Requests it refuses are
  # answered by the authorizer itself (a redirect to the sign-in page).
  action: CUSTOM
  provider:
    name: %{provider}
  rules:
    - to:
        - operation:
            hosts:
              - %{host|q}
              - "%{host}:*"
            notPaths:
              - "/oauth2/*"
              - %{item|q} #*public-path
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['gateway-label']) { $Opt['gateway-label'] = "$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')" }
    if (-not $Opt['service-namespace']) { $Opt['service-namespace'] = "$(Get-TkVal 'CFG.MONITORING_NAMESPACE')" }
    if (-not $Opt['name']) {
        $global:TkOpt['name'] = 'sign-in-' + ([string]$global:TkOpt['host']).Replace('.', '-')
    }
    $Opt['known'] = Get-TkValueTry @('grep', "name: *$($Opt['provider'])( |`$)", 'ctpl', '{{.data.mesh}}', 'configmap', 'istio', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
    if (-not $Opt['known']) {
        Invoke-TkFail @('6', "The mesh configuration has no external authorizer named '$($Opt['provider'])'. Run configure-external-authorization first.")
    }
    if (-not (Test-TkOk @('k', 'get', 'deployment', 'oauth2-proxy', "--namespace=$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')", '-o', 'name'))) {
        Invoke-TkFail @('6', "OAuth2 Proxy is not installed in namespace $(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE'). Run create-oauth2-proxy-secret and install-oauth2-proxy first.")
    }
    if (-not (Test-TkOk @('k', 'get', 'service', "$($Opt['service'])", "--namespace=$($Opt['service-namespace'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Service $($Opt['service']) was not found in namespace $($Opt['service-namespace']).")
    }
    $Opt['others'] = Get-TkValueTry @('grepv', "/$($Opt['name'])`$", 'ctpl', "{{range .items}}{{`$n := printf `"%s/%s`" .metadata.namespace .metadata.name}}{{range .spec.hosts}}{{if eq . `"$($Opt['host'])`"}}{{`$n}}{{`"\n`"}}{{end}}{{end}}{{end}}", 'virtualservices.networking.istio.io', '--all-namespaces')
    if (($Opt['others']) -and (-not $Opt['replace-route'])) {
        Invoke-TkFail @('17', "Another route already serves $($Opt['host']): $($Opt['others']). Two routes for one host compete, and the sign-in pages (/oauth2/) could be swallowed by the application route. Remove that route (delete-virtual-service, or the host entry of the istio-routing release) and run this again.")
    }
    Invoke-TkApply @($Tpl_vs_auth)
    Invoke-TkApply @($Tpl_authz_custom)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Host $($Opt['host']) now needs a sign-in. The Keycloak client of the proxy must allow the address https://$($Opt['host'])/oauth2/callback (configure-keycloak-redirect-uri --client oauth2-proxy).")
        Invoke-TkNote @("Test it: test-protected-page --host $($Opt['host']). Undo: delete-authorization-policy and delete-virtual-service with the name $($Opt['name']) in namespace $(Get-TkVal 'NS').")
    }
}

Start-Tk { Invoke-Main }
