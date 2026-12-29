# =============================================================================
# diagnose-network.ps1 - Diagnose why one pod cannot reach a Service - name, endpoints, policies, mutual TLS - with a real request from a test pod.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-network.ps1 --help   (or diagnose-network.bat /?)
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
  diagnose-network  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose why one pod cannot reach a Service - name, endpoints, policies,
  mutual TLS - with a real request from a test pod.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-network.sh --service VALUE [OPTIONS]
  Windows       diagnose-network.bat --service VALUE [OPTIONS]
  PowerShell    .\diagnose-network.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to look at

OPTIONAL ARGUMENTS
  --port VALUE          Service port [default: 8080]
  --path VALUE          Path to request [default: /]
  --from-pod VALUE      Test pod to send the request from [default: profile
                        TEST_POD_NAME]
  --from-namespace VALUE
                        Namespace of the test pod (default: the Service's
                        namespace)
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
    ./diagnose-network.sh --namespace demo --service java-api-server --path /api/hello
    ./diagnose-network.sh --namespace demo --service java-api-server --port 8080 --from-pod tk-mesh-test --from-namespace demo
  Windows
    diagnose-network.bat --namespace demo --service java-api-server --path /api/hello
    diagnose-network.bat --namespace demo --service java-api-server --port 8080 --from-pod tk-mesh-test --from-namespace demo

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get service <service> -o name
  kubectl get endpointslices --selector=kubernetes.io/service-name=<service> -o go-template=<fields>
  kubectl get pod <from-pod> --namespace=<from-namespace> -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The request is a plain GET without a token. A 401 or 403 answer therefore
  proves that the network path is fine.
  Only the status code is read; the answer's content is discarded.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list service
  get, list endpointslices
  get, list pod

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
  check-service-connectivity, diagnose-service, diagnose-dns,
  check-network-policy, diagnose-mtls, deploy-mesh-test-pod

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
Initialize-Tk @{ Name = 'diagnose-network'; Purpose = 'Diagnose why one pod cannot reach a Service - name, endpoints, policies, mutual TLS - with a real request from a test pod.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service to look at'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Service port'
Add-TkArg 'path' 'value' '/' 'path-abs' 0 'Path to request'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod to send the request from'
Add-TkArg 'from-namespace' 'value' '' 'k8sname' 0 'Namespace of the test pod (default: the Service''s namespace)'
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

function Invoke-Main {
    if (-not $Opt['from-namespace']) { $Opt['from-namespace'] = "$(Get-TkVal 'NS')" }
    Invoke-TkReport @('Network diagnostic report')
    Invoke-TkField @('Target', "$($Opt['service']).$(Get-TkVal 'NS'):$($Opt['port'])$($Opt['path'])")
    Invoke-TkField @('From', "pod $($Opt['from-pod']) in namespace $($Opt['from-namespace'])")
    Invoke-TkCheck @('The Service exists', 'ok', '', '6', 'No such Service.', 'get-services', 'kn', 'get', 'service', "$($Opt['service'])", '-o', 'name')
    Invoke-TkCheck @('The Service has a ready endpoint', 'nonempty', '', '15', 'Nobody answers behind the Service.', 'diagnose-service', 'tpl', $Tpl_ready_endpoints, 'endpointslices', "--selector=kubernetes.io/service-name=$($Opt['service'])")
    Invoke-TkShow @('Mutual TLS mode of the target namespace', 'fn', 'tk_mtls_effective', "$(Get-TkVal 'NS')")
    Invoke-TkStat @('NetworkPolicies in the target namespace', 'targetPolicies', 'count', 'kn', 'get', 'networkpolicies', '-o', 'name')
    Invoke-TkStat @('AuthorizationPolicies in the target namespace', 'authorizationPolicies', 'count', 'kn', 'get', 'authorizationpolicies.security.istio.io', '-o', 'name')
    if ((Test-TkOk @('k', 'get', 'pod', "$($Opt['from-pod'])", "--namespace=$($Opt['from-namespace'])", '-o', 'name'))) {
        Invoke-TkCheck @('The request gets an HTTP answer', 'nomatch', '^000$', '11', 'No HTTP answer at all: the name does not resolve, the connection is refused or reset, or it timed out. With STRICT mutual TLS a caller WITHOUT a sidecar is reset - use deploy-mesh-test-pod.', 'diagnose-dns check-network-policy get-mtls-status', 'fn', 'tk_pod_http', "$($Opt['from-namespace'])", "$($Opt['from-pod'])", 'GET', "http://$($Opt['service']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])$($Opt['path'])")
        Invoke-TkWcheck @('The answer is not an error status', 'nomatch', '^(4|5)[0-9][0-9]$', '20', 'The network path works - the answer is an HTTP error from the mesh or the application: 401 and 403 are access rules, 404 is routing or a wrong path, 503 means no healthy backend.', 'diagnose-401 diagnose-403 diagnose-404 diagnose-503', 'fn', 'tk_pod_http', "$($Opt['from-namespace'])", "$($Opt['from-pod'])", 'GET', "http://$($Opt['service']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])$($Opt['path'])")
    } else {
        Invoke-TkSkip @('The request gets an HTTP answer', "No test pod named $($Opt['from-pod']) in namespace $($Opt['from-namespace']). Create one with deploy-curl-test-pod (outside the mesh) or deploy-mesh-test-pod (with a sidecar).")
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
