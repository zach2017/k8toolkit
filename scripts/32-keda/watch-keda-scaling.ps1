# =============================================================================
# watch-keda-scaling.ps1 - Watch the autoscalers that KEDA made - current and desired replicas - refreshing until Ctrl+C or the time limit.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : read-only
# Help      : .\watch-keda-scaling.ps1 --help   (or watch-keda-scaling.bat /?)
#
# Generated from registry/32-keda.yaml by tools/generate.py.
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
  watch-keda-scaling  (version 1.0.0, category 32-keda)

PURPOSE
  Watch the autoscalers that KEDA made - current and desired replicas -
  refreshing until Ctrl+C or the time limit.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  refreshes the view of the KEDA components every few seconds until you stop
  it or the time limit ends.

WHEN TO USE
  - You are waiting for a change to finish.
  - You want to see behaviour over time.

USAGE
  Linux/macOS   ./watch-keda-scaling.sh [OPTIONS]
  Windows       watch-keda-scaling.bat [OPTIONS]
  PowerShell    .\watch-keda-scaling.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text (default: profile value,
                        else table)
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
    ./watch-keda-scaling.sh --namespace demo --interval 5 --timeout 10m
  Windows
    watch-keda-scaling.bat --namespace demo --interval 5 --timeout 10m

EXPECTED OUTPUT
  A table with one row per item. Columns: NAMESPACE, HPA, TARGET, CURRENT,
  DESIRED, MIN, MAX, LAST-SCALE.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get horizontalpodautoscalers --selector=scaledobject.keda.sh/name -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The watch stops by itself after --timeout.
  A workload at zero replicas shows CURRENT 0: KEDA, not the HPA, wakes it
  when a trigger becomes active.
  Start load in another terminal: generate-http-traffic or
  generate-queue-messages.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list horizontalpodautoscalers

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
  watch-replica-count, get-scaled-objects, generate-http-traffic,
  verify-scale-up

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
  https://keda.sh/docs/latest/concepts/scaling-deployments/
  https://keda.sh/docs/latest/reference/scaledobject-spec/
  https://keda.sh/docs/latest/scalers/
  https://learn.microsoft.com/azure/aks/keda-about
============================================================
'@
Initialize-Tk @{ Name = 'watch-keda-scaling'; Purpose = 'Watch the autoscalers that KEDA made - current and desired replicas - refreshing until Ctrl+C or the time limit.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'watch' 'flag' '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
Add-TkArg 'interval' 'value' '5' 'posint' 0 'Seconds between refreshes'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text' 0 'Output format: table, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{.spec.scaleTargetRef.name}}{{"\t"}}{{.status.currentReplicas}}{{"\t"}}{{.status.desiredReplicas}}{{"\t"}}{{.spec.minReplicas}}{{"\t"}}{{.spec.maxReplicas}}{{"\t"}}{{.status.lastScaleTime}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['watch'] = 'true'
    Invoke-TkList @('NAMESPACE,HPA,TARGET,CURRENT,DESIRED,MIN,MAX,LAST-SCALE', $Tpl_rows, 'horizontalpodautoscalers', '--selector=scaledobject.keda.sh/name')
}

Start-Tk { Invoke-Main }
