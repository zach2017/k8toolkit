# =============================================================================
# generate-error-report.ps1 - Produce a report that explains every well-known problem found in a namespace (evidence, causes, checks and fixes).
#
# Category  : 09-errors (Events and Error Analysis)
# Operation : read-only
# Help      : .\generate-error-report.ps1 --help   (or generate-error-report.bat /?)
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
  generate-error-report  (version 1.0.0, category 09-errors)

PURPOSE
  Produce a report that explains every well-known problem found in a
  namespace (evidence, causes, checks and fixes).

SIMPLE EXPLANATION
  Errors are the incident reports of the store: something went wrong and
  somebody wrote down what they saw. This script collects information about
  the errors and writes a report you can save or share.

WHEN TO USE
  - You need one document that says what is wrong, why it may be wrong and
    what to check next.
  - You are handing an incident over to someone else.

USAGE
  Linux/macOS   ./generate-error-report.sh [OPTIONS]
  Windows       generate-error-report.bat [OPTIONS]
  PowerShell    .\generate-error-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --include-logs        Also scan recent application logs (slower)
  --since VALUE         How far back to read logs when --include-logs is set
                        [default: 1h]
  --tail VALUE          Log lines per container to scan when --include-logs
                        is set [default: 500]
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
    ./generate-error-report.sh --namespace demo
    ./generate-error-report.sh --namespace demo --include-logs --since 30m
    ./generate-error-report.sh --namespace demo --output html --output-file ./output/error-report.html
  Windows
    generate-error-report.bat --namespace demo
    generate-error-report.bat --namespace demo --include-logs --since 30m
    generate-error-report.bat --namespace demo --output html --output-file .\output/error-report.html

EXPECTED OUTPUT
  For every recognised problem: 1) observed evidence, 2) plain-language
  explanation, 3) likely causes, 4) verification commands, 5) recommended
  actions, 6) related scripts, 7) documentation links.
  Confirmed observations and possible causes are labelled separately. No
  change is made.

WHAT IT RUNS
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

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
  summarize-errors, get-recent-errors, diagnose-namespace,
  generate-troubleshooting-report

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
Initialize-Tk @{ Name = 'generate-error-report'; Purpose = 'Produce a report that explains every well-known problem found in a namespace (evidence, causes, checks and fixes).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'include-logs' 'flag' '' '' 0 'Also scan recent application logs (slower)'
Add-TkArg 'since' 'value' '1h' 'duration' 0 'How far back to read logs when --include-logs is set'
Add-TkArg 'tail' 'value' '500' 'int' 0 'Log lines per container to scan when --include-logs is set'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_problem_text = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.300s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_state_lines = (@'
{{range $p := .items}}{{range .status.initContainerStatuses}}{{with .state.waiting}}{{$p.metadata.name}} (init) {{.reason}}: {{printf "%.160s" (or .message "")}}{{"\n"}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{$p.metadata.name}}/{{$c}} {{.reason}}: {{printf "%.160s" (or .message "")}}{{"\n"}}{{end}}{{with .state.terminated}}{{if ne .reason "Completed"}}{{$p.metadata.name}}/{{$c}} {{.reason}} exit code {{.exitCode}}{{"\n"}}{{end}}{{end}}{{with .lastState.terminated}}{{if ne .reason "Completed"}}{{$p.metadata.name}}/{{$c}} last terminated: {{.reason}} exit code {{.exitCode}}{{"\n"}}{{end}}{{end}}{{end}}{{if eq (or .status.reason "") "Evicted"}}{{$p.metadata.name}} Evicted: {{printf "%.160s" (or .status.message "")}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Error report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStat @('Warning events', 'warning_events', 'count', 'tpl', $Tpl_problem_text, 'events', '--field-selector=type=Warning')
    Invoke-TkStat @('Containers not running normally', 'abnormal_containers', 'count', 'tpl', $Tpl_state_lines, 'pods')
    Invoke-TkEvidence @('Containers that are waiting, terminated or were terminated before', 'tpl', $Tpl_state_lines, 'pods')
    Invoke-TkSection @('Known problems found in events and container states')
    Invoke-TkCatalog @('join', 'tpl', $Tpl_problem_text, 'events', '--field-selector=type=Warning', '--', 'tpl', $Tpl_state_lines, 'pods')
    if ($Opt['include-logs']) {
        Invoke-TkSection @('Known problems found in application logs')
        Invoke-TkCatalog @('fn', 'tk_logs', 'all')
    }
    Invoke-TkSection @('How to read this report')
    Invoke-TkInfoline @('Each [FOUND] block is a confirmed observation followed by POSSIBLE causes. Verify a cause with the listed commands before changing anything. Nothing was changed by this report.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
