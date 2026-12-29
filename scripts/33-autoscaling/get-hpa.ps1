# =============================================================================
# get-hpa.ps1 - List HorizontalPodAutoscalers with target, current and desired replicas, limits and who made them.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : read-only
# Help      : .\get-hpa.ps1 --help   (or get-hpa.bat /?)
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
  get-hpa  (version 1.0.0, category 33-autoscaling)

PURPOSE
  List HorizontalPodAutoscalers with target, current and desired replicas,
  limits and who made them.

SIMPLE EXPLANATION
  A HorizontalPodAutoscaler (HPA) is a thermostat for pods: it compares a
  measurement with a target and adds or removes replicas to bring them
  together.

WHEN TO USE
  - You want to see the current autoscaling rules.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-hpa.sh [OPTIONS]
  Windows       get-hpa.bat [OPTIONS]
  PowerShell    .\get-hpa.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --selector VALUE      Label selector, for example app=grocery-api
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./get-hpa.sh --namespace demo
    ./get-hpa.sh --all-namespaces --output json
  Windows
    get-hpa.bat --namespace demo
    get-hpa.bat --all-namespaces --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: NAMESPACE, NAME, TARGET, CURRENT,
  DESIRED, MIN, MAX, MADE-BY, LAST-SCALE.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get horizontalpodautoscalers [--selector=<selector>] -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  HPAs named keda-hpa-NAME belong to a KEDA ScaledObject: change the
  ScaledObject, never the HPA.
  CURRENT below MIN, or an empty DESIRED, usually means the HPA cannot read
  its metric: describe-hpa shows the reason.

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
  describe-hpa, create-hpa, get-scaled-objects, get-autoscaling-events,
  watch-hpa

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
Initialize-Tk @{ Name = 'get-hpa'; Purpose = 'List HorizontalPodAutoscalers with target, current and desired replicas, limits and who made them.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector, for example app=grocery-api'
Add-TkArg 'watch' 'flag' '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
Add-TkArg 'interval' 'value' '5' 'posint' 0 'Seconds between refreshes'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{.spec.scaleTargetRef.kind}}/{{.spec.scaleTargetRef.name}}{{"\t"}}{{.status.currentReplicas}}{{"\t"}}{{.status.desiredReplicas}}{{"\t"}}{{.spec.minReplicas}}{{"\t"}}{{.spec.maxReplicas}}{{"\t"}}{{with .metadata.labels}}{{with index . "scaledobject.keda.sh/name"}}KEDA ({{.}}){{end}}{{end}}{{"\t"}}{{.status.lastScaleTime}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $a = @('NAMESPACE,NAME,TARGET,CURRENT,DESIRED,MIN,MAX,MADE-BY,LAST-SCALE', $Tpl_rows, 'horizontalpodautoscalers')
    if ($Opt['selector']) { $a += "--selector=$($Opt['selector'])" }
    Invoke-TkList $a
}

Start-Tk { Invoke-Main }
