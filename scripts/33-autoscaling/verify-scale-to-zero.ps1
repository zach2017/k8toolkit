# =============================================================================
# verify-scale-to-zero.ps1 - Verify that a workload reaches zero replicas once its triggers are quiet.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : read-only
# Help      : .\verify-scale-to-zero.ps1 --help   (or verify-scale-to-zero.bat /?)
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
  verify-scale-to-zero  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Verify that a workload reaches zero replicas once its triggers are quiet.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script proves that the
  autoscaling rules really work as intended, using evidence instead of
  assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-scale-to-zero.sh --deployment VALUE [OPTIONS]
  Windows       verify-scale-to-zero.bat --deployment VALUE [OPTIONS]
  PowerShell    .\verify-scale-to-zero.ps1 --deployment VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --deployment VALUE    Deployment to look at

OPTIONAL ARGUMENTS
  --wait VALUE          Seconds to wait for zero replicas [default: 300]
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
    ./verify-scale-to-zero.sh --namespace demo --deployment queue-worker
    ./verify-scale-to-zero.sh --namespace demo --deployment queue-worker --wait 600
  Windows
    verify-scale-to-zero.bat --namespace demo --deployment queue-worker
    verify-scale-to-zero.bat --namespace demo --deployment queue-worker --wait 600

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get scaledobjects.keda.sh -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Zero is reached cooldownPeriod seconds after the LAST activity, checked
  every pollingInterval - allow both, plus the time pods need to stop.
  While at zero, the first request or message waits for a pod to start (a
  'cold start'): for Java that is tens of seconds.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list scaledobjects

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
  verify-scale-up, check-keda-scaler, watch-keda-scaling,
  generate-queue-messages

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
Initialize-Tk @{ Name = 'verify-scale-to-zero'; Purpose = 'Verify that a workload reaches zero replicas once its triggers are quiet.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'deployment' 'value' '' 'k8sname' 1 'Deployment to look at'
Add-TkArg 'wait' 'value' '300' 'posint' 0 'Seconds to wait for zero replicas'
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
    Invoke-TkReport @('Scale-to-zero verification')
    Invoke-TkField @('Deployment', "$($Opt['deployment'])")
    Invoke-TkCheck @('A ScaledObject with minReplicaCount 0 targets it', 'nonempty', '', '8', 'No ScaledObject allows zero replicas for this Deployment. A plain HPA can never scale to zero.', 'create-scaled-object get-scaled-objects', 'tpl', "{{range .items}}{{if and (eq .spec.scaleTargetRef.name `"$($Opt['deployment'])`") (eq (or .spec.minReplicaCount 0) 0)}}{{.metadata.name}}{{end}}{{end}}", 'scaledobjects.keda.sh')
    Invoke-TkCheck @("Ready replicas reach 0 within $($Opt['wait']) seconds", 'eq', '0', '7', 'The workload did not reach zero. A trigger is still active (messages in the queue, requests arriving), or the cooldown period has not passed.', 'check-keda-scaler get-keda-metrics consume-queue-messages', 'fn', 'tk_wait_replicas', "$(Get-TkVal 'NS')", "$($Opt['deployment'])", 'eq', '0', "$($Opt['wait'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
