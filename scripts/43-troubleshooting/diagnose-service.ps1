# =============================================================================
# diagnose-service.ps1 - Diagnose one Service - selector, matching pods, ready endpoints, ports and policies in the way.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-service.ps1 --help   (or diagnose-service.bat /?)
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
  diagnose-service  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose one Service - selector, matching pods, ready endpoints, ports and
  policies in the way.

SIMPLE EXPLANATION
  A Service is the shop's telephone number; the pods are the people who
  answer. This script checks that the number exists, that it is connected to
  somebody, and that somebody is at their desk.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-service.sh --service VALUE [OPTIONS]
  Windows       diagnose-service.bat --service VALUE [OPTIONS]
  PowerShell    .\diagnose-service.ps1 --service VALUE [OPTIONS]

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
    ./diagnose-service.sh --namespace demo --service java-api-server
    ./diagnose-service.sh --namespace identity --service keycloak --output json
  Windows
    diagnose-service.bat --namespace demo --service java-api-server
    diagnose-service.bat --namespace identity --service keycloak --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get service <service> -o go-template=<fields>
  kubectl get service <service> -o name
  kubectl get pods --selector=<sel> -o name
  kubectl get endpointslices --selector=kubernetes.io/service-name=<service> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list service
  get on the non-resource URL /version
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
  get-service-status, get-service-endpoints, get-service-selectors,
  check-service-connectivity, diagnose-503, diagnose-network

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
Initialize-Tk @{ Name = 'diagnose-service'; Purpose = 'Diagnose one Service - selector, matching pods, ready endpoints, ports and policies in the way.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service to look at'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_svc_selector_of = (@'
{{$first := true}}{{range $k, $v := .spec.selector}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
'@) -replace "`r", ''

$Tpl_svc_ports = (@'
{{range .spec.ports}}{{.name}}: port {{.port}} -> targetPort {{.targetPort}}{{with .appProtocol}} ({{.}}){{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_ready_endpoints = (@'
{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_notready_endpoints = (@'
{{range .items}}{{range .endpoints}}{{if not .conditions.ready}}{{range .addresses}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['sel'] = Get-TkValueTry @('tpl', $Tpl_svc_selector_of, 'service', "$($Opt['service'])")
    Invoke-TkReport @('Service diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Service', "$($Opt['service'])")
    Invoke-TkCheck @('The Service exists', 'ok', '', '6', 'No Service with this name in the namespace.', 'get-services', 'kn', 'get', 'service', "$($Opt['service'])", '-o', 'name')
    Invoke-TkShow @('Type and cluster IP', 'tpl', '{{.spec.type}}, {{.spec.clusterIP}}', 'service', "$($Opt['service'])")
    Invoke-TkEvidence @('Ports', 'tpl', $Tpl_svc_ports, 'service', "$($Opt['service'])")
    if ($Opt['sel']) {
        Invoke-TkField @('Selector', "$($Opt['sel'])")
        Invoke-TkCheck @('Pods match the selector', 'nonempty', '', '15', 'No pod carries all the labels of the selector. A typing mistake in a label is the most common reason.', 'get-service-selectors get-pods', 'kn', 'get', 'pods', "--selector=$($Opt['sel'])", '-o', 'name')
        Invoke-TkCheck @('At least one endpoint is ready', 'nonempty', '', '15', 'No pod behind the Service is ready, so every request fails (with Istio: HTTP 503).', 'diagnose-503 diagnose-probe-failure get-service-endpoints', 'tpl', $Tpl_ready_endpoints, 'endpointslices', "--selector=kubernetes.io/service-name=$($Opt['service'])")
        Invoke-TkWcheck @('No endpoint is unready', 'empty', '', '20', 'Pods that match but are not ready get no traffic.', 'get-pods diagnose-pod', 'tpl', $Tpl_notready_endpoints, 'endpointslices', "--selector=kubernetes.io/service-name=$($Opt['service'])")
        Invoke-TkEvidence @('Container ports of the matching pods (compare with targetPort above)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{$c := .name}}{{range .ports}}{{$n}}/{{$c}}: {{.name}} {{.containerPort}}{{"\n"}}{{end}}{{end}}{{end}}', 'pods', "--selector=$($Opt['sel'])")
    } else {
        Invoke-TkSkip @('Pods match the selector', 'The Service has no selector (ExternalName, or endpoints managed by hand).')
    }
    Invoke-TkWcheck @('Port names tell Istio the protocol', 'empty', '', '20', 'Ports without a protocol prefix in their name (http-, http2-, grpc-, tcp-, tls- ...) and without appProtocol. Istio then guesses the protocol, which costs time and can go wrong.', 'get-service-status', 'tpl', '{{range .spec.ports}}{{if not .appProtocol}}{{$n := or .name ""}}{{if not (or (eq $n "http") (eq $n "https") (eq $n "grpc") (eq $n "tcp") (eq $n "tls") (eq $n "http2") (eq (printf "%.5s" $n) "http-") (eq (printf "%.6s" $n) "http2-") (eq (printf "%.6s" $n) "https-") (eq (printf "%.5s" $n) "grpc-") (eq (printf "%.4s" $n) "tcp-") (eq (printf "%.4s" $n) "tls-"))}}{{if $n}}{{$n}}{{else}}(unnamed port {{.port}}){{end}}{{"\n"}}{{end}}{{end}}{{end}}', 'service', "$($Opt['service'])")
    Invoke-TkStat @('NetworkPolicies in the namespace (any of them may restrict the pods)', 'networkPolicies', 'count', 'kn', 'get', 'networkpolicies', '-o', 'name')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
