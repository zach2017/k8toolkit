# =============================================================================
# generate-http-traffic.ps1 - Send a bounded, rate-limited stream of HTTP requests to a demonstration Service from a test pod, in the foreground.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : CHANGE (modifies resources)
# Help      : .\generate-http-traffic.ps1 --help   (or generate-http-traffic.bat /?)
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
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
  generate-http-traffic  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Send a bounded, rate-limited stream of HTTP requests to a demonstration
  Service from a test pod, in the foreground.

SIMPLE EXPLANATION
  This is a controlled crowd: a known number of visitors, arriving no faster
  than a set pace, for a set time. Enough to make the shift manager call
  more cashiers, never enough to break the store.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-http-traffic.sh --service VALUE [OPTIONS]
  Windows       generate-http-traffic.bat --service VALUE [OPTIONS]
  PowerShell    .\generate-http-traffic.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to send requests to

OPTIONAL ARGUMENTS
  --port VALUE          Service port [default: 8080]
  --path VALUE          Path to request [default: /]
  --requests VALUE      Most requests to send (limit 20000) [default: 200]
  --rate VALUE          Requests per second, at most (limit 50) [default: 5]
  --duration VALUE      Stop after this many seconds (limit 900) [default:
                        60]
  --from-pod VALUE      Test pod that sends the requests
                        (deploy-curl-test-pod; use deploy-mesh-test-pod when
                        the target requires mutual TLS) [default: profile
                        TEST_POD_NAME]
  --allow-any-target    Allow a Service that is not labelled as part of the
                        demonstration
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --yes                 Confirm an authorized change without prompting
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./generate-http-traffic.sh --namespace demo --service java-api-server --path /api/hello --requests 200 --rate 5 --duration 60 --yes
    ./generate-http-traffic.sh --namespace demo --service java-api-server --path /api/hello --requests 2000 --rate 30 --duration 120 --from-pod tk-mesh-test --yes
  Windows
    generate-http-traffic.bat --namespace demo --service java-api-server --path /api/hello --requests 200 --rate 5 --duration 60 --yes
    generate-http-traffic.bat --namespace demo --service java-api-server --path /api/hello --requests 2000 --rate 30 --duration 120 --from-pod tk-mesh-test --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get service <service> -o go-template=<fields>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Safety limits are fixed in the script: at most 50 requests per second, 900
  seconds and 20000 requests per generator.
  The requests come from the test pod inside the cluster, one after another:
  slow answers lower the real rate, which keeps the load gentle by design.
  Ctrl+C ends this script, but the loop inside the test pod runs on until
  its own limits. To end it at once run stop-load-test: it leaves a marker
  file in the pod that the loop checks every second.
  Only the count is printed at the end (sent=N); answers are discarded. This
  demonstrates scaling, it does not measure performance.
  For a run that continues without your terminal, and with several
  generators, use start-load-test.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list service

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
  start-load-test, watch-replica-count, verify-scale-up,
  deploy-curl-test-pod, deploy-mesh-test-pod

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
  docs/26-KEDA-Autoscaling.md
  https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
  https://keda.sh/docs/latest/concepts/scaling-deployments/
============================================================
'@
Initialize-Tk @{ Name = 'generate-http-traffic'; Purpose = 'Send a bounded, rate-limited stream of HTTP requests to a demonstration Service from a test pod, in the foreground.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service to send requests to'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Service port'
Add-TkArg 'path' 'value' '/' 'path-abs' 0 'Path to request'
Add-TkArg 'requests' 'value' '200' 'posint' 0 'Most requests to send (limit 20000)'
Add-TkArg 'rate' 'value' '5' 'posint' 0 'Requests per second, at most (limit 50)'
Add-TkArg 'duration' 'value' '60' 'posint' 0 'Stop after this many seconds (limit 900)'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the requests (deploy-curl-test-pod; use deploy-mesh-test-pod when the target requires mutual TLS)'
Add-TkArg 'allow-any-target' 'flag' '' '' 0 'Allow a Service that is not labelled as part of the demonstration'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLimit @("$($Opt['rate'])", '--rate', '50', '1')
    Invoke-TkLimit @("$($Opt['duration'])", '--duration', '900', '1')
    Invoke-TkLimit @("$($Opt['requests'])", '--requests', '20000', '1')
    $Opt['part'] = Get-TkValueTry @('tpl', '{{with .metadata.labels}}{{with index . "app.kubernetes.io/part-of"}}{{.}}{{end}}{{end}}', 'service', "$($Opt['service'])")
    if ("$($Opt['part'])" -cne 'k8s-platform-toolkit') {
        if (-not $Opt['allow-any-target']) {
            Invoke-TkFail @('16', "Service $($Opt['service']) is not marked as a demonstration service (label app.kubernetes.io/part-of=k8s-platform-toolkit). Load tests only target demonstration services; pass --allow-any-target if this one is yours to test.")
        }
        Invoke-TkWarn @("Sending load to $($Opt['service']), which is not a demonstration service. Make sure you are allowed to.")
    }
    Invoke-TkConfirm @("Send up to $($Opt['requests']) requests at no more than $($Opt['rate']) per second, for at most $($Opt['duration']) seconds, to http://$($Opt['service']).$(Get-TkVal 'NS'):$($Opt['port'])$($Opt['path']).")
    Invoke-TkNote @("Sending (this script waits until the generator is done). Stop it at once from another terminal: stop-load-test --namespace $(Get-TkVal 'NS')")
    Invoke-TkNote @("Watch the effect: watch-replica-count --namespace $(Get-TkVal 'NS')")
    Invoke-TkPrint @('fn', 'tk_pod_load', "$(Get-TkVal 'NS')", "$($Opt['from-pod'])", "http://$($Opt['service']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])$($Opt['path'])", "$($Opt['requests'])", "$($Opt['duration'])", "$($Opt['rate'])")
}

Start-Tk { Invoke-Main }
