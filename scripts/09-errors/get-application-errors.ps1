# =============================================================================
# get-application-errors.ps1 - Print the error lines from the logs of an application's pods.
#
# Category  : 09-errors (Events and Error Analysis)
# Operation : read-only
# Help      : .\get-application-errors.ps1 --help   (or get-application-errors.bat /?)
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
  get-application-errors  (version 1.0.0, category 09-errors)

PURPOSE
  Print the error lines from the logs of an application's pods.

SIMPLE EXPLANATION
  Logs are the notebook an employee keeps during the shift: every line says
  what happened and when. This script reads the current logs and shows them,
  so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current logs.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-application-errors.sh [OPTIONS]
  Windows       get-application-errors.bat [OPTIONS]
  PowerShell    .\get-application-errors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Deployment whose pods to read
  --selector VALUE      Label selector of the pods (instead of --name)
  --severity VALUE      Lowest log level to keep [default: ERROR]
  --since VALUE         Only logs newer than this [default: 1h]
  --tail VALUE          Lines to read per container before filtering
                        [default: 2000]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --since-time VALUE    Only logs after this RFC 3339 time
  --previous            Read the logs of the previous (crashed) container
  --timestamps          Add a timestamp to every line
  --container VALUE     Container name (default: the pod's first container)
  --all-containers      Include every container of the pod
  --search VALUE        Only lines that match this text or regular
                        expression
  --exclude VALUE       Drop lines that match this text or regular
                        expression
  --max-pods VALUE      Read at most this many pods [default: 20]
  --no-mask             Show log lines exactly as written (by default values
                        that look like passwords or tokens are replaced with
                        ***)
  --follow              Keep streaming new lines until Ctrl+C
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json (default: profile value,
                        else text)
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
    ./get-application-errors.sh --namespace demo --name grocery-api
    ./get-application-errors.sh --namespace demo --selector app=grocery-api --since 15m --exclude health
    ./get-application-errors.sh --namespace demo --severity WARN --output json --output-file ./output/errors.json
  Windows
    get-application-errors.bat --namespace demo --name grocery-api
    get-application-errors.bat --namespace demo --selector app=grocery-api --since 15m --exclude health
    get-application-errors.bat --namespace demo --severity WARN --output json --output-file .\output/errors.json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get deployment <name> -o go-template=<fields>
  kubectl logs --selector=<labels> [--since --tail --previous --timestamps -c <container>]
  kubectl logs <each pod> [--since --tail --previous --timestamps -c <container>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Error lines are found by text markers (ERROR, FATAL, Exception, 'Caused
  by:', Java stack frames). Applications that log in another style need
  --search.
  Values that look like passwords or tokens are replaced with *** unless
  --no-mask is given.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  get, list pods
  get pods/log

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
  search-logs, get-java-logs, summarize-errors, get-recent-errors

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
Initialize-Tk @{ Name = 'get-application-errors'; Purpose = 'Print the error lines from the logs of an application''s pods.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 0 'Deployment whose pods to read'
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector of the pods (instead of --name)'
Add-TkArg 'severity' 'value' 'ERROR' 'enum:ERROR,WARN,INFO,DEBUG' 0 'Lowest log level to keep'
Add-TkArg 'since' 'value' '1h' 'duration' 0 'Only logs newer than this'
Add-TkArg 'tail' 'value' '2000' 'int' 0 'Lines to read per container before filtering'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'since-time' 'value' '' 'time' 0 'Only logs after this RFC 3339 time'
Add-TkArg 'previous' 'flag' '' '' 0 'Read the logs of the previous (crashed) container'
Add-TkArg 'timestamps' 'flag' '' '' 0 'Add a timestamp to every line'
Add-TkArg 'container' 'value' '' 'k8sname' 0 'Container name (default: the pod''s first container)'
Add-TkArg 'all-containers' 'flag' '' '' 0 'Include every container of the pod'
Add-TkArg 'search' 'value' '' 'regex' 0 'Only lines that match this text or regular expression'
Add-TkArg 'exclude' 'value' '' 'regex' 0 'Drop lines that match this text or regular expression'
Add-TkArg 'max-pods' 'value' '20' 'posint' 0 'Read at most this many pods'
Add-TkArg 'no-mask' 'flag' '' '' 0 'Show log lines exactly as written (by default values that look like passwords or tokens are replaced with ***)'
Add-TkArg 'follow' 'flag' '' '' 0 'Keep streaming new lines until Ctrl+C'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json' 0 'Output format: text, json (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_selector_of = (@'
{{$first := true}}{{range $k, $v := .spec.selector.matchLabels}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkConflict @('name', 'selector')
    if ($Opt['name']) {
        $Opt['sel'] = Get-TkValue @('tpl', $Tpl_selector_of, 'deployment', "$($Opt['name'])")
        Invoke-TkLogs @('selector', "$($Opt['sel'])")
    } elseif ($Opt['selector']) {
        Invoke-TkLogs @('selector', "$($Opt['selector'])")
    } else {
        Invoke-TkLogs @('all')
    }
}

Start-Tk { Invoke-Main }
