# =============================================================================
# get-restart-history.ps1 - List containers that restarted, with the reason, exit code and time of the last termination.
#
# Category  : 09-errors (Events and Error Analysis)
# Operation : read-only
# Help      : .\get-restart-history.ps1 --help   (or get-restart-history.bat /?)
#
# Generated from registry/09-errors.yaml by tools/generate.py.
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
  get-restart-history  (version 1.0.0, category 09-errors)

PURPOSE
  List containers that restarted, with the reason, exit code and time of the
  last termination.

SIMPLE EXPLANATION
  A pod is like one employee at a workstation: the place where the work
  actually happens. This script reads the current pods and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current pods.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-restart-history.sh [OPTIONS]
  Windows       get-restart-history.bat [OPTIONS]
  PowerShell    .\get-restart-history.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pod VALUE           Pod name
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
    ./get-restart-history.sh --namespace demo
    ./get-restart-history.sh --namespace demo --output json
  Windows
    get-restart-history.bat --namespace demo
    get-restart-history.bat --namespace demo --output json

EXPECTED OUTPUT
  One row per container that has restarted at least once. 'No resources
  found' means nothing restarted.

WHAT IT RUNS
  kubectl get pods [--selector=<selector>] [--field-selector=metadata.name=<pod>] -o
  go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Kubernetes remembers only the most recent termination of each container.
  Exit code 137 = killed (often OOMKilled), 143 = asked to stop (SIGTERM), 1
  = the application reported an error.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods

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
  get-termination-reasons, get-previous-logs, get-pod-restarts,
  diagnose-crashloop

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
  https://kubernetes.io/docs/tasks/debug/debug-application/
  https://kubernetes.io/docs/reference/kubectl/generated/kubectl_events/
============================================================
'@
Initialize-Tk @{ Name = 'get-restart-history'; Purpose = 'List containers that restarted, with the reason, exit code and time of the last termination.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 0 'Pod name'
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
{{range $p := .items}}{{range .status.containerStatuses}}{{if gt .restartCount 0}}{{$p.metadata.namespace}}{{"\t"}}{{$p.metadata.name}}{{"\t"}}{{.name}}{{"\t"}}{{.restartCount}}{{"\t"}}{{.lastState.terminated.reason}}{{"\t"}}{{.lastState.terminated.exitCode}}{{"\t"}}{{.lastState.terminated.startedAt}}{{"\t"}}{{.lastState.terminated.finishedAt}}{{"\t"}}{{.state.running.startedAt}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $a = @('NAMESPACE,POD,CONTAINER,RESTARTS,LAST-REASON,EXIT-CODE,LAST-STARTED,LAST-FINISHED:age,RUNNING-SINCE', $Tpl_rows, 'pods')
    if ($Opt['selector']) { $a += "--selector=$($Opt['selector'])" }
    if ($Opt['pod']) { $a += "--field-selector=metadata.name=$($Opt['pod'])" }
    Invoke-TkList $a
}

Start-Tk { Invoke-Main }
