# =============================================================================
# get-resource-metrics.ps1 - Show the current CPU and memory use of the pods in a namespace (optionally per container).
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : read-only
# Help      : .\get-resource-metrics.ps1 --help   (or get-resource-metrics.bat /?)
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
  get-resource-metrics  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Show the current CPU and memory use of the pods in a namespace (optionally
  per container).

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script reads the current
  autoscaling rules and shows them, so you can see what exists and how it is
  doing.

WHEN TO USE
  - You want to see the current autoscaling rules.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-resource-metrics.sh [OPTIONS]
  Windows       get-resource-metrics.bat [OPTIONS]
  PowerShell    .\get-resource-metrics.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --containers          Show each container separately
  --sort-by VALUE       Sort by this column
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./get-resource-metrics.sh --namespace demo
    ./get-resource-metrics.sh --namespace demo --containers --sort-by cpu
  Windows
    get-resource-metrics.bat --namespace demo
    get-resource-metrics.bat --namespace demo --containers --sort-by cpu

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl top pods [--containers] [--sort-by=<sort-by>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  CPU is in millicores (1000m = one core), memory in mebibytes. The numbers
  are averages over the last 15 to 60 seconds.
  An HPA with a CPU target compares this use with the pod's CPU REQUEST, not
  with its limit: no request, no percentage.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get pods and nodes in metrics.k8s.io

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
  check-metrics-api, get-pod-resource-usage, get-hpa, check-scaling-target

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
Initialize-Tk @{ Name = 'get-resource-metrics'; Purpose = 'Show the current CPU and memory use of the pods in a namespace (optionally per container).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'containers' 'flag' '' '' 0 'Show each container separately'
Add-TkArg 'sort-by' 'value' '' 'enum:cpu,memory' 0 'Sort by this column'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('top', 'pods')
    if ($Opt['containers']) { $a += '--containers' }
    if ($Opt['sort-by']) { $a += "--sort-by=$($Opt['sort-by'])" }
    Invoke-TkKn $a
}

Start-Tk { Invoke-Main }
