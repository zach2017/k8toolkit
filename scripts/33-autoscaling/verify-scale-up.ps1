# =============================================================================
# verify-scale-up.ps1 - Verify that a Deployment scaled UP to at least a given number of ready replicas.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : read-only
# Help      : .\verify-scale-up.ps1 --help   (or verify-scale-up.bat /?)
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
  verify-scale-up  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Verify that a Deployment scaled UP to at least a given number of ready
  replicas.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script proves that the
  autoscaling rules really work as intended, using evidence instead of
  assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-scale-up.sh --deployment VALUE [OPTIONS]
  Windows       verify-scale-up.bat --deployment VALUE [OPTIONS]
  PowerShell    .\verify-scale-up.ps1 --deployment VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --deployment VALUE    Deployment to look at

OPTIONAL ARGUMENTS
  --min-replicas VALUE  Replicas that must be ready at least [default: 2]
  --wait VALUE          Seconds to wait [default: 300]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./verify-scale-up.sh --namespace demo --deployment java-api-server
    ./verify-scale-up.sh --namespace demo --deployment java-api-server --min-replicas 3 --wait 240
  Windows
    verify-scale-up.bat --namespace demo --deployment java-api-server
    verify-scale-up.bat --namespace demo --deployment java-api-server --min-replicas 3 --wait 240

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <deployment> -o name
  kubectl get deployment <deployment> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Start the load first (generate-http-traffic or generate-queue-messages),
  then run this script. Java pods need time to become ready: allow two to
  three minutes.
  The script only watches; it creates no load and changes nothing.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployment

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
  watch-replica-count, get-autoscaling-events, generate-http-traffic,
  stop-load-test, generate-scaling-report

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
Initialize-Tk @{ Name = 'verify-scale-up'; Purpose = 'Verify that a Deployment scaled UP to at least a given number of ready replicas.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'deployment' 'value' '' 'k8sname' 1 'Deployment to look at'
Add-TkArg 'min-replicas' 'value' '2' 'int' 0 'Replicas that must be ready at least'
Add-TkArg 'wait' 'value' '300' 'posint' 0 'Seconds to wait'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Scale-up verification')
    Invoke-TkField @('Deployment', "$($Opt['deployment'])")
    Invoke-TkField @('Expected', "at least $($Opt['min-replicas']) ready replica(s) within $($Opt['wait']) seconds")
    Invoke-TkCheck @('The Deployment exists', 'ok', '', '6', 'Not found in this namespace.', 'get-deployments', 'kn', 'get', 'deployment', "$($Opt['deployment'])", '-o', 'name')
    Invoke-TkCheck @("There are at least $($Opt['min-replicas']) ready replica(s)", 'ok', '', '7', 'The workload did not scale up in time. The autoscaler may not see the load (metric unreadable or threshold not reached), may be at its maximum, or new pods may be Pending or slow to start.', 'describe-hpa check-keda-scaler get-pods get-autoscaling-events', 'fn', 'tk_wait_replicas', "$(Get-TkVal 'NS')", "$($Opt['deployment'])", 'ge', "$($Opt['min-replicas'])", "$($Opt['wait'])")
    Invoke-TkShow @('Ready replicas now', 'tpl', '{{or .status.readyReplicas 0}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
