# =============================================================================
# diagnose-loadbalancer.ps1 - Diagnose a Service of type LoadBalancer - external address, events and the pods behind it.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-loadbalancer.ps1 --help   (or diagnose-loadbalancer.bat /?)
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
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
  diagnose-loadbalancer  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose a Service of type LoadBalancer - external address, events and the
  pods behind it.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-loadbalancer.sh --service VALUE [OPTIONS]
  Windows       diagnose-loadbalancer.bat --service VALUE [OPTIONS]
  PowerShell    .\diagnose-loadbalancer.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to look at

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
    ./diagnose-loadbalancer.sh --namespace istio-ingress --service istio-ingressgateway
  Windows
    diagnose-loadbalancer.bat --namespace istio-ingress --service istio-ingressgateway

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
  kubectl get service <service> -o go-template=<fields>
  kubectl get endpointslices --selector=kubernetes.io/service-name=<service> -o go-template=<fields>
  kubectl get service <service> -o jsonpath={.spec.externalTrafficPolicy}
  kubectl get events --field-selector=involvedObject.name=<service>,type=Warning -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  On Azure AKS a public load balancer and its public IP address cost money
  while they exist.
  With externalTrafficPolicy Local only nodes that run a matching pod pass
  the cloud's health check - by design.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list service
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
  check-loadbalancer-status, get-ingress-gateway-status, diagnose-service,
  diagnose-istio-gateway, diagnose-aks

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'diagnose-loadbalancer'; Purpose = 'Diagnose a Service of type LoadBalancer - external address, events and the pods behind it.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service to look at'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_ready_endpoints = (@'
{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Load balancer diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Service', "$($Opt['service'])")
    Invoke-TkCheck @('The Service exists', 'ok', '', '6', 'No such Service.', 'get-services', 'kn', 'get', 'service', "$($Opt['service'])", '-o', 'name')
    Invoke-TkCheck @('The Service is of type LoadBalancer', 'eq', 'LoadBalancer', '8', 'Only Services of type LoadBalancer get an external address.', 'get-service-status', 'kn', 'get', 'service', "$($Opt['service'])", '-o', 'jsonpath={.spec.type}')
    Invoke-TkCheck @('An external address was assigned', 'nonempty', '', '15', 'No address yet. On a cloud this takes a minute or two; if it stays empty the cloud refused (quota, subnet, a wrong annotation). Kind and Docker Desktop have no load balancer: use the NodePort mapping or port-forward-ingress-gateway.', 'check-loadbalancer-status get-namespace-events', 'tpl', '{{range .status.loadBalancer.ingress}}{{with .ip}}{{.}}{{end}}{{with .hostname}}{{.}}{{end}}{{"\n"}}{{end}}', 'service', "$($Opt['service'])")
    Invoke-TkCheck @('The Service has a ready endpoint', 'nonempty', '', '15', 'The load balancer has nothing healthy to send traffic to.', 'diagnose-service', 'tpl', $Tpl_ready_endpoints, 'endpointslices', "--selector=kubernetes.io/service-name=$($Opt['service'])")
    Invoke-TkShow @('externalTrafficPolicy', 'kn', 'get', 'service', "$($Opt['service'])", '-o', 'jsonpath={.spec.externalTrafficPolicy}')
    Invoke-TkEvidence @('Annotations (cloud load balancer settings)', 'tpl', '{{range $k, $v := .metadata.annotations}}{{if ne $k "kubectl.kubernetes.io/last-applied-configuration"}}{{$k}}={{$v}}{{"\n"}}{{end}}{{end}}', 'service', "$($Opt['service'])")
    Invoke-TkWcheck @('No warning events for the Service', 'empty', '', '20', 'What the cloud controller reported.', 'get-namespace-events', 'last', '8', 'tpl', $Tpl_warn_events, 'events', "--field-selector=involvedObject.name=$($Opt['service']),type=Warning")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
