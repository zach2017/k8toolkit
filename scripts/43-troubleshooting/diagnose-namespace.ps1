# =============================================================================
# diagnose-namespace.ps1 - Diagnose a namespace - which workloads are unhealthy, and the first evidence why.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-namespace.ps1 --help   (or diagnose-namespace.bat /?)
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
  diagnose-namespace  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose a namespace - which workloads are unhealthy, and the first
  evidence why.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-namespace.sh [OPTIONS]
  Windows       diagnose-namespace.bat [OPTIONS]
  PowerShell    .\diagnose-namespace.ps1 [OPTIONS]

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
    ./diagnose-namespace.sh --namespace demo
    ./diagnose-namespace.sh --namespace identity --output markdown
  Windows
    diagnose-namespace.bat --namespace demo
    diagnose-namespace.bat --namespace identity --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o jsonpath={.status.phase}
  kubectl get deployments -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get persistentvolumeclaims -o go-template=<fields>
  kubectl get resourcequotas -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list namespace
  get, list deployments
  get, list pods
  get, list persistentvolumeclaims
  get, list resourcequotas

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
  get-namespace-status, get-namespace-errors, diagnose-deployment,
  diagnose-pod, diagnose-cluster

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
Initialize-Tk @{ Name = 'diagnose-namespace'; Purpose = 'Diagnose a namespace - which workloads are unhealthy, and the first evidence why.'; Deps = 'kubectl' } $TkHelp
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

$Tpl_unscheduled = (@'
{{range .items}}{{if eq .status.phase "Pending"}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "PodScheduled") (eq .status "False")}}{{$n}}: {{printf "%.300s" .message}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_imagepull = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_crashloop = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .state.waiting}}{{if eq .reason "CrashLoopBackOff"}}{{$n}}/{{$c}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_waiting = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}} (init): {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_oom = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{with .state.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_pvc_unbound = (@'
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}} (class {{with .spec.storageClassName}}{{.}}{{else}}default{{end}}, {{.spec.resources.requests.storage}}){{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Namespace diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The namespace exists and is Active', 'eq', 'Active', '6', 'The namespace does not exist, or is being deleted (Terminating).', 'list-namespaces get-namespace-status', 'k', 'get', 'namespace', "$(Get-TkVal 'NS')", '-o', 'jsonpath={.status.phase}')
    Invoke-TkCheck @('Every Deployment has its replicas ready', 'empty', '', '15', 'Deployments with fewer ready replicas than wanted.', 'diagnose-deployment get-deployment-status', 'tpl', $Tpl_deploy_not_ready, 'deployments')
    Invoke-TkCheck @('No pod is waiting for a node', 'empty', '', '15', 'The scheduler could not place these pods; its message says why.', 'diagnose-pending-pod', 'tpl', $Tpl_unscheduled, 'pods')
    Invoke-TkCheck @('No image fails to download', 'empty', '', '15', 'Images that cannot be pulled.', 'diagnose-image-pull', 'tpl', $Tpl_imagepull, 'pods')
    Invoke-TkCheck @('No container is in a crash loop', 'empty', '', '15', 'Containers that start and die again and again.', 'diagnose-crashloop get-previous-logs', 'tpl', $Tpl_crashloop, 'pods')
    Invoke-TkCheck @('No container is blocked for another reason', 'empty', '', '15', 'Containers that wait: a missing ConfigMap or Secret (CreateContainerConfigError), a bad command, a failed init container ...', 'diagnose-pod get-pod-events', 'tpl', $Tpl_waiting, 'pods')
    Invoke-TkWcheck @('No container was killed for using too much memory', 'empty', '', '20', 'Containers that hit their memory limit (OOMKilled).', 'diagnose-oom', 'tpl', $Tpl_oom, 'pods')
    Invoke-TkCheck @('Every volume claim is Bound', 'empty', '', '15', 'PersistentVolumeClaims without a volume.', 'diagnose-storage', 'tpl', $Tpl_pvc_unbound, 'persistentvolumeclaims')
    Invoke-TkWcheck @('No resource quota is exhausted', 'empty', '', '20', 'Quotas at their limit: new pods are refused.', 'get-namespace-quota', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{$u := .status.used}}{{range $k, $h := .status.hard}}{{if eq $h (index $u $k)}}{{$n}}: {{$k}} used {{index $u $k}} of {{$h}}{{"\n"}}{{end}}{{end}}{{end}}', 'resourcequotas')
    Invoke-TkWcheck @('No recent warning events', 'empty', '', '20', 'The latest warnings in the namespace.', 'get-namespace-events get-namespace-errors', 'last', '12', 'tpl', $Tpl_warn_events, 'events', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
