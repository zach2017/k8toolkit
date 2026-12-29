# =============================================================================
# stop-load-test.ps1 - Stop a running load test at once - delete the load test Job and tell a foreground traffic generator to end.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : CHANGE (modifies resources)
# Help      : .\stop-load-test.ps1 --help   (or stop-load-test.bat /?)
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
  stop-load-test  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Stop a running load test at once - delete the load test Job and tell a
  foreground traffic generator to end.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script stops an activity that
  this toolkit started.

WHEN TO USE
  - You want the load test to end now.

USAGE
  Linux/macOS   ./stop-load-test.sh [OPTIONS]
  Windows       stop-load-test.bat [OPTIONS]
  PowerShell    .\stop-load-test.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the Job [default: tk-load-test]
  --from-pod VALUE      Test pod in which generate-http-traffic may be
                        running [default: profile TEST_POD_NAME]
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
    ./stop-load-test.sh --namespace demo --dry-run
    ./stop-load-test.sh --namespace demo
  Windows
    stop-load-test.bat --namespace demo --dry-run
    stop-load-test.bat --namespace demo

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get job <name> -o go-template=<fields>
  kubectl get job <name> -o name
  kubectl delete job <name> --cascade=foreground --wait=false (adds --dry-run=server with --dry-run)
  kubectl get pod <from-pod> -o name
  kubectl exec <from-pod> -- touch /tmp/tk-stop-traffic

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Only Jobs that start-load-test created are deleted.
  No confirmation is asked: stopping load is always safe.
  The marker file only matters to generate-http-traffic, which removes it
  again when it starts.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list job
  delete job
  get, list pod
  create pods/exec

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  start-load-test, verify-scale-down, watch-replica-count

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
Initialize-Tk @{ Name = 'stop-load-test'; Purpose = 'Stop a running load test at once - delete the load test Job and tell a foreground traffic generator to end.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' 'tk-load-test' 'k8sname' 0 'Name of the Job'
Add-TkArg 'from-pod' 'value' '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod in which generate-http-traffic may be running'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['isload'] = Get-TkValueTry @('tpl', '{{with .metadata.labels}}{{with index . "tk.toolkit/load-test"}}{{.}}{{end}}{{end}}', 'job', "$($Opt['name'])")
    if (-not (Test-TkOk @('kn', 'get', 'job', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkNote @("No load test Job named $($Opt['name']) in namespace $(Get-TkVal 'NS').")
    } else {
        if ("$($Opt['isload'])" -cne 'true') {
            Invoke-TkFail @('16', "Job $($Opt['name']) was not started by start-load-test (it lacks the label tk.toolkit/load-test=true). Refusing to delete it.")
        }
        Invoke-TkMutate @("Stop load test $($Opt['name']) (delete the Job and its pods)", 'delete', 'job', "$($Opt['name'])", '--cascade=foreground', '--wait=false')
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @('Stopped. Autoscalers scale back down after their quiet period.')
        }
    }
    if ((Test-TkOk @('kn', 'get', 'pod', "$($Opt['from-pod'])", '-o', 'name'))) {
        if ($Opt['dry-run']) {
            Invoke-TkNote @("PREVIEW ONLY: would leave the marker file /tmp/tk-stop-traffic in pod $($Opt['from-pod']), which ends a running generate-http-traffic.")
        } else {
            Invoke-TkKnTry @('exec', "$($Opt['from-pod'])", '--', 'touch', '/tmp/tk-stop-traffic')
            if ("$($global:TkS.Rc)" -ceq '0') {
                Invoke-TkNote @("Told any traffic generator in pod $($Opt['from-pod']) to end; it stops within a second or two.")
            } else {
                Invoke-TkWarn @("Could not reach pod $($Opt['from-pod']). A foreground traffic generator there ends by itself after its --duration.")
            }
        }
    }
}

Start-Tk { Invoke-Main }
