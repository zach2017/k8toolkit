# =============================================================================
# diagnose-crashloop.ps1 - Diagnose containers that crash again and again - exit code, reason, restarts and what to read next.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-crashloop.ps1 --help   (or diagnose-crashloop.bat /?)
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
  diagnose-crashloop  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose containers that crash again and again - exit code, reason,
  restarts and what to read next.

SIMPLE EXPLANATION
  A crash loop is a cashier who faints every time the shop opens. Sending in
  the same cashier again does not help - find out why: no breakfast (out of
  memory), a missing key (configuration), or the door hit them (a liveness
  probe that is too strict).

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-crashloop.sh [OPTIONS]
  Windows       diagnose-crashloop.bat [OPTIONS]
  PowerShell    .\diagnose-crashloop.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pod VALUE           Look at this pod only (default: every pod in the
                        namespace)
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
    ./diagnose-crashloop.sh --namespace demo
    ./diagnose-crashloop.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde
  Windows
    diagnose-crashloop.bat --namespace demo
    diagnose-crashloop.bat --namespace demo --pod java-api-server-7d9c8b6f5d-abcde

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods [<sel>] -o go-template=<fields>
  kubectl get events --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Exit code 1: the application reported an error - read get-previous-logs.
  137: killed, almost always memory. 143: stopped by Kubernetes, usually by
  a failing liveness probe. 127 or 126: the command does not exist or may
  not be executed.
  Java: an application that needs 40 seconds to start with a liveness probe
  after 10 seconds is restarted forever. Use a startup probe (the toolkit's
  chart does).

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
  get-crashloop-pods, get-previous-logs, get-restart-history, diagnose-oom,
  diagnose-probe-failure, diagnose-java-startup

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
Initialize-Tk @{ Name = 'diagnose-crashloop'; Purpose = 'Diagnose containers that crash again and again - exit code, reason, restarts and what to read next.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 0 'Look at this pod only (default: every pod in the namespace)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_crashloop = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .state.waiting}}{{if eq .reason "CrashLoopBackOff"}}{{$n}}/{{$c}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_last_term = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{$n}}/{{$c}}: {{.reason}}, exit code {{.exitCode}}, at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_oom = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{with .state.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_waiting = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}} (init): {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['sel'] = ''
    if ($Opt['pod']) {
        $Opt['sel'] = "--field-selector=metadata.name=$($Opt['pod'])"
    }
    Invoke-TkReport @('Crash loop diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    $a = @('No container is in a crash loop', 'empty', '', '15', 'The program starts and exits, Kubernetes restarts it with growing pauses (10 s, 20 s ... up to 5 min). The exit code and the previous log tell why.', 'get-previous-logs get-pod-events', 'tpl', $Tpl_crashloop, 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkCheck $a
    $a = @('How containers last ended (pod/container: reason, exit code, time, restarts)', 'tpl', $Tpl_last_term, 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkEvidence $a
    $a = @('No container was killed for memory', 'empty', '', '20', 'OOMKilled (exit code 137): the memory limit is lower than what the application needs.', 'diagnose-oom', 'tpl', $Tpl_oom, 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkWcheck $a
    $a = @('No container is blocked by missing configuration', 'empty', '', '20', 'CreateContainerConfigError: a ConfigMap, Secret or key that the pod refers to does not exist.', 'check-secret-exists get-configmaps', 'grep', 'CreateContainerConfigError', 'tpl', $Tpl_waiting, 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkWcheck $a
    $a = @('Liveness probes (a probe that is too impatient kills a slow starter)', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{with .livenessProbe}}{{$n}}: initial delay {{.initialDelaySeconds}}s, every {{.periodSeconds}}s, fails after {{.failureThreshold}} misses{{"\n"}}{{end}}{{end}}{{end}}', 'pods')
    if ($Opt['pod']) { $a += "$($Opt['sel'])" }
    Invoke-TkEvidence $a
    Invoke-TkWcheck @('No ''Killing'' or ''BackOff'' events', 'empty', '', '20', 'Recent kubelet events about restarts.', 'get-pod-events', 'last', '8', 'grep', '(BackOff|Killing|Unhealthy)', 'tpl', $Tpl_warn_events, 'events', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
