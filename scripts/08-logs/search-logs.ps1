# =============================================================================
# search-logs.ps1 - Search the logs of a pod, of pods matching a label selector, or of a whole namespace.
#
# Category  : 08-logs (Logs)
# Operation : read-only
# Help      : .\search-logs.ps1 --help   (or search-logs.bat /?)
#
# Generated from registry/08-logs.yaml by tools/generate.py.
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
  search-logs  (version 1.0.0, category 08-logs)

PURPOSE
  Search the logs of a pod, of pods matching a label selector, or of a whole
  namespace.

SIMPLE EXPLANATION
  Logs are the notebook an employee keeps during the shift: every line says
  what happened and when. This script looks through the logs for the text
  you give it.

WHEN TO USE
  - You know what you are looking for but not where it is.

USAGE
  Linux/macOS   ./search-logs.sh --search VALUE [OPTIONS]
  Windows       search-logs.bat --search VALUE [OPTIONS]
  PowerShell    .\search-logs.ps1 --search VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --search VALUE        Text or regular expression to look for
                        (case-insensitive)

OPTIONAL ARGUMENTS
  --pod VALUE           Pod name
  --selector VALUE      Label selector, for example app=grocery-api
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --since VALUE         Only logs newer than this, for example 30m
  --since-time VALUE    Only logs after this RFC 3339 time
  --tail VALUE          Number of most recent lines [default: 200]
  --previous            Read the logs of the previous (crashed) container
  --timestamps          Add a timestamp to every line
  --container VALUE     Container name (default: the pod's first container)
  --all-containers      Include every container of the pod
  --exclude VALUE       Drop lines that match this text or regular
                        expression
  --severity VALUE      Only lines of this log level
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
    ./search-logs.sh --namespace demo --search Exception --since 1h
    ./search-logs.sh --namespace demo --selector app=grocery-api --search 'timeout|refused' --exclude health
    ./search-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --search 'status=5[0-9][0-9]' --output json
  Windows
    search-logs.bat --namespace demo --search Exception --since 1h
    search-logs.bat --namespace demo --selector app=grocery-api --search 'timeout|refused' --exclude health
    search-logs.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --search 'status=5[0-9][0-9]' --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl logs <pod> [--since --tail --previous --timestamps -c <container>]
  kubectl logs --selector=<labels> [--since --tail --previous --timestamps -c <container>]
  kubectl logs <each pod> [--since --tail --previous --timestamps -c <container>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  --search, --exclude and --severity are applied on your computer after the
  lines are fetched. They are case-insensitive regular expressions.
  --severity ERROR keeps lines with an error marker (ERROR, FATAL,
  Exception, 'Caused by:' and Java stack frames). WARN adds warnings, INFO
  adds info lines.
  Masking is a safety net, not a guarantee: review logs before you share
  them.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods
  get pods/log

COMMON ERRORS
  - No logs because the container has not started: see get-pod-events.
  - 'previous terminated container not found': the container never
    restarted; run without --previous.
  - Forbidden (exit 5): your account needs the pods/log permission in this
    namespace.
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
  filter-logs, get-application-errors, summarize-errors, export-logs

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
  https://kubernetes.io/docs/concepts/cluster-administration/logging/
  https://kubernetes.io/docs/reference/kubectl/generated/kubectl_logs/
============================================================
'@
Initialize-Tk @{ Name = 'search-logs'; Purpose = 'Search the logs of a pod, of pods matching a label selector, or of a whole namespace.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 0 'Pod name'
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector, for example app=grocery-api'
Add-TkArg 'search' 'value' '' 'regex' 1 'Text or regular expression to look for (case-insensitive)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'since' 'value' '' 'duration' 0 'Only logs newer than this, for example 30m'
Add-TkArg 'since-time' 'value' '' 'time' 0 'Only logs after this RFC 3339 time'
Add-TkArg 'tail' 'value' '200' 'int' 0 'Number of most recent lines'
Add-TkArg 'previous' 'flag' '' '' 0 'Read the logs of the previous (crashed) container'
Add-TkArg 'timestamps' 'flag' '' '' 0 'Add a timestamp to every line'
Add-TkArg 'container' 'value' '' 'k8sname' 0 'Container name (default: the pod''s first container)'
Add-TkArg 'all-containers' 'flag' '' '' 0 'Include every container of the pod'
Add-TkArg 'exclude' 'value' '' 'regex' 0 'Drop lines that match this text or regular expression'
Add-TkArg 'severity' 'value' '' 'enum:ERROR,WARN,INFO,DEBUG' 0 'Only lines of this log level'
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

function Invoke-Main {
    Invoke-TkConflict @('pod', 'selector')
    if ($Opt['pod']) {
        Invoke-TkLogs @('pod', "$($Opt['pod'])")
    } elseif ($Opt['selector']) {
        Invoke-TkLogs @('selector', "$($Opt['selector'])")
    } else {
        Invoke-TkLogs @('all')
    }
}

Start-Tk { Invoke-Main }
