# =============================================================================
# get-service-status.ps1 - Check that a Service exists, selects pods and has ready endpoints.
#
# Category  : 10-services (Services)
# Operation : read-only
# Help      : .\get-service-status.ps1 --help   (or get-service-status.bat /?)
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
  get-service-status  (version 1.0.0, category 10-services)

PURPOSE
  Check that a Service exists, selects pods and has ready endpoints.

SIMPLE EXPLANATION
  A Service is like the phone number of a department: you call one number
  and whoever is on duty answers. This script reads the current services and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current services.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-service-status.sh --service VALUE [OPTIONS]
  Windows       get-service-status.bat --service VALUE [OPTIONS]
  PowerShell    .\get-service-status.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
  --output-file VALUE   Save the result to this file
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
    ./get-service-status.sh --namespace demo --service grocery-api
    ./get-service-status.sh --namespace demo --service grocery-api --output json
  Windows
    get-service-status.bat --namespace demo --service grocery-api
    get-service-status.bat --namespace demo --service grocery-api --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get service <service> -o name
  kubectl get service <service> -o jsonpath={.spec.type}
  kubectl get service <service> -o jsonpath={.spec.clusterIP}
  kubectl get service <service> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>
  kubectl get endpointslices --selector=kubernetes.io/service-name=<service> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list service
  get, list pods
  get, list endpointslices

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
  diagnose-service, get-service-endpoints, check-service-connectivity,
  describe-service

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
Initialize-Tk @{ Name = 'get-service-status'; Purpose = 'Check that a Service exists, selects pods and has ready endpoints.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_svc_ports = (@'
{{range .spec.ports}}{{or .name "(unnamed)"}}: {{.port}} -> {{.targetPort}}/{{.protocol}}{{if .nodePort}} nodePort {{.nodePort}}{{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_svc_selector_of = (@'
{{$first := true}}{{range $k, $v := .spec.selector}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
'@) -replace "`r", ''

$Tpl_names = (@'
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_ready_addresses = (@'
{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_notready_addresses = (@'
{{range .items}}{{range .endpoints}}{{if not .conditions.ready}}{{range .addresses}}{{.}}{{end}}{{with .targetRef}} ({{.kind}}/{{.name}}){{end}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_unnamed_ports = (@'
{{range .spec.ports}}{{if not .name}}port {{.port}} has no name{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_lb_ingress = (@'
{{range .status.loadBalancer.ingress}}{{or .ip .hostname}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Service status')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Service', "$($Opt['service'])")
    Invoke-TkCheck @('The Service exists', 'ok', '', '6', 'No Service with this name in the namespace.', 'get-services', 'kn', 'get', 'service', "$($Opt['service'])", '-o', 'name')
    Invoke-TkShow @('Type', 'kn', 'get', 'service', "$($Opt['service'])", '-o', 'jsonpath={.spec.type}')
    Invoke-TkShow @('Cluster IP', 'kn', 'get', 'service', "$($Opt['service'])", '-o', 'jsonpath={.spec.clusterIP}')
    Invoke-TkEvidence @('Ports (service port -> pod port)', 'tpl', $Tpl_svc_ports, 'service', "$($Opt['service'])")
    $Opt['sel'] = Get-TkValueTry @('tpl', $Tpl_svc_selector_of, 'service', "$($Opt['service'])")
    if ($Opt['sel']) {
        Invoke-TkField @('Selector', "$($Opt['sel'])")
        Invoke-TkCheck @('The selector matches at least one pod', 'nonempty', '', '15', 'No pod carries the labels the Service selects, so the Service has nowhere to send traffic. Compare the selector with the pod labels.', 'get-service-selectors get-pods', 'tpl', $Tpl_names, 'pods', "--selector=$($Opt['sel'])")
        Invoke-TkCheck @('At least one endpoint is ready', 'nonempty', '', '15', 'The Service has no ready endpoint. Requests will fail (HTTP 503 through Istio, connection refused or timeout otherwise).', 'get-service-endpoints get-unhealthy-pods diagnose-service', 'tpl', $Tpl_ready_addresses, 'endpointslices', "--selector=kubernetes.io/service-name=$($Opt['service'])")
        Invoke-TkWcheck @('No endpoint is not-ready', 'empty', '', '15', 'These addresses belong to pods that are not Ready; they receive no traffic.', 'get-pod-conditions diagnose-probe-failure', 'tpl', $Tpl_notready_addresses, 'endpointslices', "--selector=kubernetes.io/service-name=$($Opt['service'])")
    } else {
        Invoke-TkSkip @('Selector checks', 'the Service has no selector (ExternalName, or endpoints are managed by hand)')
    }
    Invoke-TkWcheck @('Every port has a name', 'empty', '', '8', 'Istio uses the port name (http, grpc, tcp ...) to choose the protocol. Unnamed ports are treated as plain TCP.', 'get-service-ports update-service', 'tpl', $Tpl_unnamed_ports, 'service', "$($Opt['service'])")
    if ((Test-TkOk @('kn', 'get', 'service', "$($Opt['service'])", '-o', 'jsonpath={.spec.type}'))) {
        $Opt['stype'] = Get-TkValueTry @('kn', 'get', 'service', "$($Opt['service'])", '-o', 'jsonpath={.spec.type}')
        if ("$($Opt['stype'])" -ceq 'LoadBalancer') {
            Invoke-TkWcheck @('The load balancer has an address', 'nonempty', '', '15', 'The cloud (or local) load balancer has not assigned an address yet. On Kind and bare metal this needs an add-on such as cloud-provider-kind or MetalLB.', 'check-loadbalancer-status get-service-external-ip', 'tpl', $Tpl_lb_ingress, 'service', "$($Opt['service'])")
        }
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
