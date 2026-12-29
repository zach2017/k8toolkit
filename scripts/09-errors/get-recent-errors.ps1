# =============================================================================
# get-recent-errors.ps1 - Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts).
#
# Category  : 09-errors (Events and Error Analysis)
# Operation : read-only
# Help      : .\get-recent-errors.ps1 --help   (or get-recent-errors.bat /?)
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
  get-recent-errors  (version 1.0.0, category 09-errors)

PURPOSE
  Show what went wrong recently in a namespace (warning events, containers
  in error states, failed pods, restarts).

SIMPLE EXPLANATION
  Errors are the incident reports of the store: something went wrong and
  somebody wrote down what they saw. This script reads the current errors
  and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - First look when someone says 'the application is broken'.
  - After a deployment or a cluster change.

USAGE
  Linux/macOS   ./get-recent-errors.sh [OPTIONS]
  Windows       get-recent-errors.bat [OPTIONS]
  PowerShell    .\get-recent-errors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --since VALUE         How far back to look for events [default: 30m]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./get-recent-errors.sh --namespace demo
    ./get-recent-errors.sh --namespace demo --since 2h --output json
    ./get-recent-errors.sh --namespace demo --fail-on-warning
  Windows
    get-recent-errors.bat --namespace demo
    get-recent-errors.bat --namespace demo --since 2h --output json
    get-recent-errors.bat --namespace demo --fail-on-warning

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Events older than about one hour are usually gone from the cluster.
  Restart counts are totals since the pod started, not only inside the time
  window.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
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
  summarize-errors, generate-error-report, get-application-errors,
  diagnose-namespace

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
Initialize-Tk @{ Name = 'get-recent-errors'; Purpose = 'Show what went wrong recently in a namespace (warning events, containers in error states, failed pods, restarts).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'since' 'value' '30m' 'duration' 0 'How far back to look for events'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_event_lines = (@'
{{range .items}}{{or .lastTimestamp .eventTime .metadata.creationTimestamp}}{{"\t"}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.200s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_state_lines = (@'
{{range $p := .items}}{{range .status.initContainerStatuses}}{{with .state.waiting}}{{$p.metadata.name}} (init) {{.reason}}: {{printf "%.160s" (or .message "")}}{{"\n"}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{$p.metadata.name}}/{{$c}} {{.reason}}: {{printf "%.160s" (or .message "")}}{{"\n"}}{{end}}{{with .state.terminated}}{{if ne .reason "Completed"}}{{$p.metadata.name}}/{{$c}} {{.reason}} exit code {{.exitCode}}{{"\n"}}{{end}}{{end}}{{with .lastState.terminated}}{{if ne .reason "Completed"}}{{$p.metadata.name}}/{{$c}} last terminated: {{.reason}} exit code {{.exitCode}}{{"\n"}}{{end}}{{end}}{{end}}{{if eq (or .status.reason "") "Evicted"}}{{$p.metadata.name}} Evicted: {{printf "%.160s" (or .status.message "")}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_failed_pods = (@'
{{range .items}}{{if or (eq .status.phase "Failed") (eq .status.phase "Unknown")}}{{.metadata.name}}: {{.status.phase}} {{or .status.reason ""}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_restarted = (@'
{{range $p := .items}}{{range .status.containerStatuses}}{{if gt .restartCount 0}}{{$p.metadata.name}}/{{.name}}: {{.restartCount}} restart(s){{with .lastState.terminated}}, last reason {{.reason}} (exit {{.exitCode}}){{end}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Recent errors')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Looking back', "$($Opt['since'])")
    Invoke-TkStat @('Warning events in the time window', 'warning_events', 'count', 'newer', "$($Opt['since'])", 'tpl', $Tpl_event_lines, 'events', '--field-selector=type=Warning')
    Invoke-TkWcheck @('No warning events in the time window', 'empty', '', '15', 'Kubernetes recorded warnings. The newest are listed below.', 'get-warning-events get-failed-events', 'last', '20', 'newer', "$($Opt['since'])", 'tpl', $Tpl_event_lines, 'events', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkWcheck @('No container is waiting or terminated with an error', 'empty', '', '15', 'These containers are not running normally right now.', 'get-pod-errors diagnose-pod get-previous-logs', 'tpl', $Tpl_state_lines, 'pods')
    Invoke-TkWcheck @('No pod is in phase Failed or Unknown', 'empty', '', '15', 'These pods ended with an error or lost contact with their node.', 'get-failed-pods describe-pod', 'tpl', $Tpl_failed_pods, 'pods')
    Invoke-TkWcheck @('No container has restarted', 'empty', '', '15', 'Restarts mean a container crashed, was killed for memory, or failed its liveness probe.', 'get-restart-history get-termination-reasons', 'tpl', $Tpl_restarted, 'pods')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
