# =============================================================================
# export-logs.ps1 - Save the logs of pods to files, one file per pod, for an incident record or a support case.
#
# Category  : 08-logs (Logs)
# Operation : local (no cluster change)
# Help      : .\export-logs.ps1 --help   (or export-logs.bat /?)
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
  export-logs  (version 1.0.0, category 08-logs)

PURPOSE
  Save the logs of pods to files, one file per pod, for an incident record
  or a support case.

SIMPLE EXPLANATION
  Logs are the notebook an employee keeps during the shift: every line says
  what happened and when. This script saves a copy of the logs to a file.

WHEN TO USE
  - You want to keep, compare or share the current state.

USAGE
  Linux/macOS   ./export-logs.sh [OPTIONS]
  Windows       export-logs.bat [OPTIONS]
  PowerShell    .\export-logs.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pod VALUE           Pod name
  --selector VALUE      Label selector, for example app=grocery-api
  --output-dir VALUE    Folder for the log files (default:
                        output/logs-TIMESTAMP)
  --tail VALUE          Number of most recent lines per container [default:
                        1000]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --since VALUE         Only logs newer than this, for example 30m
  --since-time VALUE    Only logs after this RFC 3339 time
  --previous            Read the logs of the previous (crashed) container
  --timestamps          Add a timestamp to every line
  --container VALUE     Container name (default: the pod's first container)
  --all-containers      Include every container of the pod
  --search VALUE        Only lines that match this text or regular
                        expression
  --exclude VALUE       Drop lines that match this text or regular
                        expression
  --severity VALUE      Only lines of this log level
  --max-pods VALUE      Read at most this many pods [default: 20]
  --no-mask             Show log lines exactly as written (by default values
                        that look like passwords or tokens are replaced with
                        ***)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, json, csv, markdown (default:
                        profile value, else table)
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
    ./export-logs.sh --namespace demo
    ./export-logs.sh --namespace demo --selector app=grocery-api --since 2h --output-dir ./output/incident-42
    ./export-logs.sh --namespace demo --pod crash --previous
  Windows
    export-logs.bat --namespace demo
    export-logs.bat --namespace demo --selector app=grocery-api --since 2h --output-dir .\output/incident-42
    export-logs.bat --namespace demo --pod crash --previous

EXPECTED OUTPUT
  A table with one row per pod: lines saved, file name and status.
  One file per pod in the output folder. Nothing in the cluster is changed.

WHAT IT RUNS
  kubectl logs <pod> [--since --tail --previous --timestamps -c <container>]
  kubectl logs --selector=<labels> [--since --tail --previous --timestamps -c <container>]
  kubectl logs <each pod> [--since --tail --previous --timestamps -c <container>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Files are written with private permissions on Linux and macOS.
  Credentials are masked unless --no-mask is given. Still review the files
  before sending them to anyone.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  export-events, generate-error-report, collect-support-bundle,
  get-namespace-logs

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
Initialize-Tk @{ Name = 'export-logs'; Purpose = 'Save the logs of pods to files, one file per pod, for an incident record or a support case.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 0 'Pod name'
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector, for example app=grocery-api'
Add-TkArg 'output-dir' 'value' '' 'path' 0 'Folder for the log files (default: output/logs-TIMESTAMP)'
Add-TkArg 'tail' 'value' '1000' 'int' 0 'Number of most recent lines per container'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'since' 'value' '' 'duration' 0 'Only logs newer than this, for example 30m'
Add-TkArg 'since-time' 'value' '' 'time' 0 'Only logs after this RFC 3339 time'
Add-TkArg 'previous' 'flag' '' '' 0 'Read the logs of the previous (crashed) container'
Add-TkArg 'timestamps' 'flag' '' '' 0 'Add a timestamp to every line'
Add-TkArg 'container' 'value' '' 'k8sname' 0 'Container name (default: the pod''s first container)'
Add-TkArg 'all-containers' 'flag' '' '' 0 'Include every container of the pod'
Add-TkArg 'search' 'value' '' 'regex' 0 'Only lines that match this text or regular expression'
Add-TkArg 'exclude' 'value' '' 'regex' 0 'Drop lines that match this text or regular expression'
Add-TkArg 'severity' 'value' '' 'enum:ERROR,WARN,INFO,DEBUG' 0 'Only lines of this log level'
Add-TkArg 'max-pods' 'value' '20' 'posint' 0 'Read at most this many pods'
Add-TkArg 'no-mask' 'flag' '' '' 0 'Show log lines exactly as written (by default values that look like passwords or tokens are replaced with ***)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,markdown' 0 'Output format: table, json, csv, markdown (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkConflict @('pod', 'selector')
    if (-not $Opt['output-dir']) { $Opt['output-dir'] = "$(Get-TkVal 'OUT')/logs-$(Get-TkVal 'STAMP')" }
    if ($Opt['pod']) {
        Invoke-TkLogsExport @("$($Opt['output-dir'])", 'pod', "$($Opt['pod'])")
    } elseif ($Opt['selector']) {
        Invoke-TkLogsExport @("$($Opt['output-dir'])", 'selector', "$($Opt['selector'])")
    } else {
        Invoke-TkLogsExport @("$($Opt['output-dir'])", 'all')
    }
}

Start-Tk { Invoke-Main }
