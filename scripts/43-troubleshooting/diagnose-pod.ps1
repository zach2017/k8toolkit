# =============================================================================
# diagnose-pod.ps1 - Diagnose one pod - scheduling, containers, exit codes, restarts, readiness and events.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-pod.ps1 --help   (or diagnose-pod.bat /?)
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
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
  diagnose-pod  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose one pod - scheduling, containers, exit codes, restarts, readiness
  and events.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-pod.sh --pod VALUE [OPTIONS]
  Windows       diagnose-pod.bat --pod VALUE [OPTIONS]
  PowerShell    .\diagnose-pod.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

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
    ./diagnose-pod.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde
    ./diagnose-pod.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde --output markdown
  Windows
    diagnose-pod.bat --namespace demo --pod java-api-server-7d9c8b6f5d-abcde
    diagnose-pod.bat --namespace demo --pod java-api-server-7d9c8b6f5d-abcde --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <pod> -o name
  kubectl get pod <pod> -o go-template=<fields>
  kubectl get events --field-selector=involvedObject.name=<pod>,type=Warning -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Exit codes: 0 finished normally, 1 the application reported an error, 137
  killed (usually out of memory), 143 stopped by Kubernetes (SIGTERM).
  Log lines are not shown here. Read them with get-pod-logs and
  get-previous-logs, which hide passwords and tokens.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod

COMMON ERRORS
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
  get-pod-status, get-pod-events, get-pod-logs, get-previous-logs,
  diagnose-crashloop, diagnose-probe-failure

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
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'diagnose-pod'; Purpose = 'Diagnose one pod - scheduling, containers, exit codes, restarts, readiness and events.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_cond = (@'
{{range .status.conditions}}{{.type}}={{.status}}{{with .reason}} ({{.}}){{end}}{{with .message}}: {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Pod diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Pod', "$($Opt['pod'])")
    Invoke-TkCheck @('The pod exists', 'ok', '', '6', 'No pod with this name in the namespace. Pods of a Deployment get new names when they are replaced: list them with get-pods.', 'get-pods', 'kn', 'get', 'pod', "$($Opt['pod'])", '-o', 'name')
    Invoke-TkShow @('Phase, node, start time', 'tpl', '{{.status.phase}}, {{with .spec.nodeName}}{{.}}{{else}}no node{{end}}, {{.status.startTime}}', 'pod', "$($Opt['pod'])")
    Invoke-TkCheck @('The pod was scheduled to a node', 'empty', '', '15', 'The scheduler could not place the pod; its message says what is missing (CPU, memory, a matching node, a volume).', 'diagnose-pending-pod', 'tpl', '{{range .status.conditions}}{{if and (eq .type "PodScheduled") (eq .status "False")}}{{.message}}{{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkCheck @('Every init container finished', 'empty', '', '15', 'An init container failed or still runs; the main containers wait for it.', 'get-init-container-logs', 'tpl', '{{range .status.initContainerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if ne .reason "PodInitializing"}}{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{with .state.terminated}}{{if ne .exitCode 0}}{{$c}}: exit code {{.exitCode}} ({{.reason}}){{"\n"}}{{end}}{{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkCheck @('No container is waiting', 'empty', '', '15', 'ImagePullBackOff: the image cannot be downloaded. CrashLoopBackOff: the program exits right after start. CreateContainerConfigError: a ConfigMap, Secret or key is missing. RunContainerError: the command cannot be started.', 'diagnose-image-pull diagnose-crashloop get-pod-events', 'tpl', '{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkEvidence @('How each container last ended (reason, exit code, time, restarts)', 'tpl', '{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{$c}}: {{.reason}}, exit code {{.exitCode}}, at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkWcheck @('No container was killed for using too much memory', 'empty', '', '20', 'The container reached its memory limit and the kernel killed it (exit code 137).', 'diagnose-oom', 'tpl', '{{range .status.containerStatuses}}{{$c := .name}}{{with .lastState.terminated}}{{if eq .reason "OOMKilled"}}{{$c}}{{"\n"}}{{end}}{{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkCheck @('Every container is ready', 'empty', '', '15', 'The container runs but its readiness probe fails, so it gets no traffic.', 'diagnose-probe-failure get-pod-logs', 'tpl', '{{if eq .status.phase "Running"}}{{range .status.containerStatuses}}{{if not .ready}}{{.name}}{{"\n"}}{{end}}{{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkEvidence @('Conditions', 'tpl', $Tpl_cond, 'pod', "$($Opt['pod'])")
    Invoke-TkWcheck @('No warning events for the pod', 'empty', '', '20', 'What Kubernetes reported about this pod.', 'get-pod-events', 'last', '10', 'tpl', $Tpl_warn_events, 'events', "--field-selector=involvedObject.name=$($Opt['pod']),type=Warning")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
