# =============================================================================
# generate-troubleshooting-report.ps1 - Write a troubleshooting report of a namespace - every current problem with its evidence, in one document.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : .\generate-troubleshooting-report.ps1 --help   (or generate-troubleshooting-report.bat /?)
#
# Generated from registry/44-reporting.yaml by tools/generate.py.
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
  generate-troubleshooting-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a troubleshooting report of a namespace - every current problem with
  its evidence, in one document.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-troubleshooting-report.sh [OPTIONS]
  Windows       generate-troubleshooting-report.bat [OPTIONS]
  PowerShell    .\generate-troubleshooting-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./generate-troubleshooting-report.sh --namespace demo --output-file ./reports/troubleshooting-demo.md
    ./generate-troubleshooting-report.sh --namespace demo --output html --output-file ./reports/troubleshooting-demo.html
  Windows
    generate-troubleshooting-report.bat --namespace demo --output-file .\reports/troubleshooting-demo.md
    generate-troubleshooting-report.bat --namespace demo --output html --output-file .\reports/troubleshooting-demo.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get persistentvolumeclaims -o go-template=<fields>
  kubectl get endpointslices -o go-template=<fields>
  kubectl get horizontalpodautoscalers -o go-template=<fields>
  kubectl get jobs -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  This is the overview. For the reasoning behind one problem run the
  matching diagnose-* script, named under each finding.
  No log lines are included; add them with export-logs, which masks
  passwords and tokens.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
  get, list pods
  get, list persistentvolumeclaims
  get, list endpointslices
  get, list horizontalpodautoscalers
  get, list jobs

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
  generate-error-report, diagnose-namespace, collect-support-bundle,
  generate-full-platform-report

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
  docs/10-Script-Reference.md
  https://kubernetes.io/docs/reference/kubectl/quick-reference/
  https://prometheus.io/docs/prometheus/latest/querying/basics/
============================================================
'@
Initialize-Tk @{ Name = 'generate-troubleshooting-report'; Purpose = 'Write a troubleshooting report of a namespace - every current problem with its evidence, in one document.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_deploy_not_ready = (@'
{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_bad_containers = (@'
{{range $p := .items}}{{range .status.containerStatuses}}{{if or (and .state.waiting (ne .state.waiting.reason "ContainerCreating") (ne .state.waiting.reason "PodInitializing")) (and .state.terminated (ne .state.terminated.reason "Completed"))}}{{$p.metadata.name}}/{{.name}}: {{if .state.waiting}}{{.state.waiting.reason}}{{with .state.waiting.message}} - {{printf "%.120s" .}}{{end}}{{else}}{{.state.terminated.reason}} (exit {{.state.terminated.exitCode}}){{end}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_restarts = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$n}}/{{.name}}: {{.restartCount}} restarts{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_pvc_unbound = (@'
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Troubleshooting report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkCheck @('Every Deployment has its replicas ready', 'empty', '', '15', 'Deployments that are not ready.', 'diagnose-deployment', 'tpl', $Tpl_deploy_not_ready, 'deployments')
    Invoke-TkCheck @('Every pod is ready', 'empty', '', '15', 'Pods that are not ready.', 'diagnose-pod', 'tpl', $Tpl_not_ready_pods, 'pods')
    Invoke-TkCheck @('No container is waiting or failed', 'empty', '', '15', 'Containers that cannot run (reason and message).', 'diagnose-pod diagnose-image-pull diagnose-crashloop', 'tpl', $Tpl_bad_containers, 'pods')
    Invoke-TkWcheck @('No container restarted often', 'empty', '', '20', 'Containers with more than three restarts.', 'diagnose-crashloop diagnose-oom', 'tpl', $Tpl_restarts, 'pods')
    Invoke-TkCheck @('Every volume claim is Bound', 'empty', '', '15', 'Unbound claims.', 'diagnose-storage', 'tpl', $Tpl_pvc_unbound, 'persistentvolumeclaims')
    Invoke-TkCheck @('Every Service with a selector has a ready endpoint', 'empty', '', '15', 'Services nobody answers behind.', 'diagnose-service diagnose-503', 'tpl', '{{range .items}}{{$svc := index .metadata.labels "kubernetes.io/service-name"}}{{$ready := 0}}{{range .endpoints}}{{if .conditions.ready}}{{$ready = 1}}{{end}}{{end}}{{if eq $ready 0}}{{$svc}}{{"\n"}}{{end}}{{end}}', 'endpointslices')
    Invoke-TkWcheck @('Every autoscaler can read its metrics', 'empty', '', '20', 'HPAs whose ScalingActive condition is False.', 'diagnose-hpa diagnose-keda', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "ScalingActive") (eq .status "False")}}{{$n}}: {{.reason}}{{"\n"}}{{end}}{{end}}{{end}}', 'horizontalpodautoscalers')
    Invoke-TkWcheck @('Every Job finished without failures', 'empty', '', '20', 'Jobs with failed pods.', 'get-failed-jobs get-job-logs', 'tpl', '{{range .items}}{{if .status.failed}}{{.metadata.name}}: failed {{.status.failed}} time(s){{"\n"}}{{end}}{{end}}', 'jobs')
    Invoke-TkEvidence @('Warning events (latest 20)', 'last', '20', 'tpl', $Tpl_warn_events, 'events', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
