# =============================================================================
# diagnose-dns.ps1 - Diagnose name resolution in the cluster - CoreDNS, its Service, and a lookup from a test pod.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-dns.ps1 --help   (or diagnose-dns.bat /?)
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
  diagnose-dns  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose name resolution in the cluster - CoreDNS, its Service, and a
  lookup from a test pod.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-dns.sh [OPTIONS]
  Windows       diagnose-dns.bat [OPTIONS]
  PowerShell    .\diagnose-dns.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name to look up from the test pod [default:
                        kubernetes.default.svc.cluster.local]
  --from-pod VALUE      Test pod to look up from (deploy-curl-test-pod)
                        [default: profile TEST_POD_NAME]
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
    ./diagnose-dns.sh --namespace demo
    ./diagnose-dns.sh --namespace demo --name keycloak.identity.svc.cluster.local
  Windows
    diagnose-dns.bat --namespace demo
    diagnose-dns.bat --namespace demo --name keycloak.identity.svc.cluster.local

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --namespace=kube-system --selector=k8s-app=kube-dns -o
  go-template=<fields>
  kubectl get endpointslices --namespace=kube-system --selector=kubernetes.io/service-name=kube-dns
  -o go-template=<fields>
  kubectl get pods --namespace=kube-system --selector=k8s-app=kube-dns -o go-template=<fields>
  kubectl get pod <from-pod> -o name
  kubectl exec <from-pod> -- nslookup <name>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Names inside the cluster have the form
  SERVICE.NAMESPACE.svc.cluster.local; inside the same namespace SERVICE
  alone is enough.
  Names like shop.demo.local are NOT cluster names: your computer resolves
  them (hosts file, configure-demo-hosts).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
  get, list endpointslices
  get, list pods
  get, list pod

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-cluster-dns-status, check-dns-resolution, deploy-curl-test-pod,
  check-network-policy, diagnose-network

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
Initialize-Tk @{ Name = 'diagnose-dns'; Purpose = 'Diagnose name resolution in the cluster - CoreDNS, its Service, and a lookup from a test pod.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' 'kubernetes.default.svc.cluster.local' 'str' 0 'Name to look up from the test pod'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod to look up from (deploy-curl-test-pod)'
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

$Tpl_restarts = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$n}}/{{.name}}: {{.restartCount}} restarts{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('DNS diagnostic report')
    Invoke-TkField @('Namespace of the test pod', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('CoreDNS has ready replicas', 'match', '^[1-9]', '15', 'No CoreDNS replica is ready: nothing in the cluster can resolve names.', 'get-pods get-pod-logs', 'ctpl', '{{range .items}}{{or .status.readyReplicas 0}}{{"\n"}}{{end}}', 'deployments', '--namespace=kube-system', '--selector=k8s-app=kube-dns')
    Invoke-TkCheck @('The DNS Service has ready endpoints', 'nonempty', '', '15', 'The kube-dns Service has no ready endpoint.', 'get-service-endpoints', 'ctpl', $Tpl_ready_endpoints, 'endpointslices', '--namespace=kube-system', '--selector=kubernetes.io/service-name=kube-dns')
    Invoke-TkWcheck @('CoreDNS did not restart recently', 'empty', '', '20', 'CoreDNS pods with many restarts (often a loop in the node''s resolv.conf, or too little memory).', 'get-previous-logs', 'ctpl', $Tpl_restarts, 'pods', '--namespace=kube-system', '--selector=k8s-app=kube-dns')
    if ((Test-TkOk @('kn', 'get', 'pod', "$($Opt['from-pod'])", '-o', 'name'))) {
        Invoke-TkCheck @("A pod can resolve $($Opt['name'])", 'ok', '', '11', 'The lookup failed inside the test pod. If CoreDNS is healthy, a NetworkPolicy may block DNS (UDP and TCP port 53 to kube-system).', 'check-network-policy get-network-policies', 'px', "$($Opt['from-pod'])", 'nslookup', "$($Opt['name'])")
    } else {
        Invoke-TkSkip @("A pod can resolve $($Opt['name'])", "No test pod named $($Opt['from-pod']) in namespace $(Get-TkVal 'NS'). Create one with deploy-curl-test-pod, then run this script again.")
    }
    Invoke-TkStat @('NetworkPolicies in the namespace (an egress policy must allow DNS)', 'networkPolicies', 'count', 'kn', 'get', 'networkpolicies', '-o', 'name')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
