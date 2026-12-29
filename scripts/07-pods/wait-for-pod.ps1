# =============================================================================
# wait-for-pod.ps1 - Wait until a pod is Ready (or another condition holds), up to the time limit.
#
# Category  : 07-pods (Pod Management)
# Operation : read-only
# Help      : .\wait-for-pod.ps1 --help   (or wait-for-pod.bat /?)
#
# Generated from registry/07-pods.yaml by tools/generate.py.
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
  wait-for-pod  (version 1.0.0, category 07-pods)

PURPOSE
  Wait until a pod is Ready (or another condition holds), up to the time
  limit.

SIMPLE EXPLANATION
  A pod is like one employee at a workstation: the place where the work
  actually happens. This script waits, up to a time limit, until the pods
  reach the state you asked for.

WHEN TO USE
  - A following step needs the pod to be ready first.
  - In automation, between two steps.

USAGE
  Linux/macOS   ./wait-for-pod.sh --pod VALUE [OPTIONS]
  Windows       wait-for-pod.bat --pod VALUE [OPTIONS]
  PowerShell    .\wait-for-pod.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

OPTIONAL ARGUMENTS
  --for VALUE           Condition to wait for, in kubectl wait syntax
                        [default: condition=Ready]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./wait-for-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    ./wait-for-pod.sh --pod grocery-api-7d9f8b6c5-x2x4q --for jsonpath={.status.phase}=Running --timeout 2m
  Windows
    wait-for-pod.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    wait-for-pod.bat --pod grocery-api-7d9f8b6c5-x2x4q --for jsonpath={.status.phase}=Running --timeout 2m

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl wait --for=<for> pod/<pod> --timeout=<timeout>s

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, watch pod

COMMON ERRORS
  - Timeout (exit 7): the pod did not reach the condition in time.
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
  wait-for-deployment, get-pod-conditions, diagnose-pod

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
  https://kubernetes.io/docs/concepts/workloads/pods/
  https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
============================================================
'@
Initialize-Tk @{ Name = 'wait-for-pod'; Purpose = 'Wait until a pod is Ready (or another condition holds), up to the time limit.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name'
Add-TkArg 'for' 'value' 'condition=Ready' 'str' 0 'Condition to wait for, in kubectl wait syntax'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkNote @("Waiting up to $($Opt['timeout'])s for pod/$($Opt['pod']): $($Opt['for'])")
    Invoke-TkWait @("--for=$($Opt['for'])", "pod/$($Opt['pod'])")
    Invoke-TkNote @('Condition met.')
}

Start-Tk { Invoke-Main }
