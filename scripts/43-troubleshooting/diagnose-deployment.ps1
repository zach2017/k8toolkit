# =============================================================================
# diagnose-deployment.ps1 - Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-deployment.ps1 --help   (or diagnose-deployment.bat /?)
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
  diagnose-deployment  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose one Deployment - rollout, pods, images, probes, Service match and
  sidecar.

SIMPLE EXPLANATION
  A Deployment that is not ready is like a shop counter with no cashier:
  this script asks, in order, whether a cashier was hired (scheduled), has
  arrived (image), keeps fainting (crash loop), and has opened the till
  (ready).

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-deployment.sh --deployment VALUE [OPTIONS]
  Windows       diagnose-deployment.bat --deployment VALUE [OPTIONS]
  PowerShell    .\diagnose-deployment.ps1 --deployment VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --deployment VALUE    Deployment to look at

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
    ./diagnose-deployment.sh --namespace demo --deployment java-api-server
    ./diagnose-deployment.sh --namespace demo --deployment grocery-api --output json
  Windows
    diagnose-deployment.bat --namespace demo --deployment java-api-server
    diagnose-deployment.bat --namespace demo --deployment grocery-api --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <deployment> -o go-template=<fields>
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>
  kubectl get services -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The 'A Service selects these pods' line lists every Service with its
  selector; compare it with the pod selector shown at the top.
  For Java applications continue with diagnose-java-startup and
  check-java-health.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  get, list namespace
  get on the non-resource URL /version
  get, list pods
  get, list services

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
  get-deployment-status, get-deployment-errors, diagnose-pod,
  diagnose-probe-failure, diagnose-java-startup, diagnose-service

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
Initialize-Tk @{ Name = 'diagnose-deployment'; Purpose = 'Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'deployment' 'value' '' 'k8sname' 1 'Deployment to look at'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_selector_of = (@'
{{$first := true}}{{range $k, $v := .spec.selector.matchLabels}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
'@) -replace "`r", ''

$Tpl_ns_injection = (@'
{{with .metadata.labels}}{{with index . "istio-injection"}}{{.}}{{end}}{{with index . "istio.io/rev"}}rev={{.}}{{end}}{{end}}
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

$Tpl_images_of = (@'
{{range .spec.template.spec.containers}}{{.name}}={{.image}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_probes = (@'
{{range .spec.template.spec.containers}}{{.name}}:{{with .startupProbe}} startup {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (up to {{.failureThreshold}} x {{.periodSeconds}}s);{{end}}{{with .readinessProbe}} readiness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}};{{end}}{{with .livenessProbe}} liveness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (initial delay {{.initialDelaySeconds}}s){{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_no_readiness = (@'
{{range .spec.template.spec.containers}}{{if not .readinessProbe}}{{.name}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_no_sidecar = (@'
{{range .items}}{{if eq .status.phase "Running"}}{{$n := .metadata.name}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['sel'] = Get-TkValueTry @('tpl', $Tpl_selector_of, 'deployment', "$($Opt['deployment'])")
    if (-not $Opt['sel']) {
        Invoke-TkFail @('6', "Deployment $($Opt['deployment']) was not found in namespace $(Get-TkVal 'NS') (or it has no label selector).")
    }
    $Opt['inj'] = Get-TkValueTry @('ctpl', $Tpl_ns_injection, 'namespace', "$(Get-TkVal 'NS')")
    Invoke-TkReport @('Deployment diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Deployment', "$($Opt['deployment'])")
    Invoke-TkField @('Pod selector', "$($Opt['sel'])")
    Invoke-TkCheck @('All wanted replicas are ready', 'empty', '', '15', 'Fewer replicas are ready than wanted.', 'get-deployment-status get-pods', 'tpl', '{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}ready {{or .status.readyReplicas 0}} of {{.spec.replicas}}{{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkCheck @('The rollout is not stuck', 'empty', '', '15', 'The rollout did not finish in time (ProgressDeadlineExceeded): the new pods never became ready, so the old ones were kept.', 'get-deployment-history rollback-deployment', 'tpl', '{{range .status.conditions}}{{if and (eq .type "Progressing") (eq .status "False")}}{{.reason}}: {{.message}}{{"\n"}}{{end}}{{if and (eq .type "ReplicaFailure") (eq .status "True")}}{{.reason}}: {{.message}}{{"\n"}}{{end}}{{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkCheck @('The scheduler placed every pod', 'empty', '', '15', 'Pods without a node.', 'diagnose-pending-pod', 'tpl', $Tpl_unscheduled, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkCheck @('Every image can be downloaded', 'empty', '', '15', 'An image cannot be pulled: wrong name or tag, a private registry without credentials, or (on Kind) an image that was not loaded into the cluster.', 'diagnose-image-pull', 'tpl', $Tpl_imagepull, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkCheck @('No container is in a crash loop', 'empty', '', '15', 'The application starts and exits again. The reason is in its previous log.', 'diagnose-crashloop get-previous-logs', 'tpl', $Tpl_crashloop, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkCheck @('No container is blocked for another reason', 'empty', '', '15', 'A container cannot be created - typically a ConfigMap, Secret or key that the pod refers to does not exist.', 'get-pod-events check-secret-exists', 'tpl', $Tpl_waiting, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkWcheck @('No container was killed for memory', 'empty', '', '20', 'The memory limit is too low for the application (or it leaks).', 'diagnose-oom', 'tpl', $Tpl_oom, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkEvidence @('Images', 'tpl', $Tpl_images_of, 'deployment', "$($Opt['deployment'])")
    Invoke-TkEvidence @('Probes', 'tpl', $Tpl_probes, 'deployment', "$($Opt['deployment'])")
    Invoke-TkWcheck @('Every container has a readiness probe', 'empty', '', '20', 'Without a readiness probe a pod receives traffic the moment it starts, ready or not.', 'check-deployment-readiness', 'tpl', $Tpl_no_readiness, 'deployment', "$($Opt['deployment'])")
    Invoke-TkWcheck @('A Service selects these pods', 'nonempty', '', '20', 'No Service in the namespace has a selector that is part of this pod selector. Other workloads cannot reach the pods by a stable name.', 'get-service-selectors create-clusterip-service', 'tpl', '{{range .items}}{{$s := .metadata.name}}{{range $k, $v := .spec.selector}}{{$k}}={{$v}} {{end}}{{if .spec.selector}}<- {{$s}}{{"\n"}}{{end}}{{end}}', 'services')
    if ($Opt['inj']) {
        Invoke-TkCheck @('Every running pod has its Istio sidecar', 'empty', '', '8', 'The namespace injects sidecars, but these pods have none: they were started before injection was switched on, or they opt out.', 'restart-injected-deployment diagnose-sidecar', 'tpl', $Tpl_no_sidecar, 'pods', "--selector=$($Opt['sel'])")
    } else {
        Invoke-TkSkip @('Every running pod has its Istio sidecar', 'The namespace is not labelled for sidecar injection.')
    }
    Invoke-TkWcheck @('No recent warning events for its pods', 'empty', '', '20', 'The latest warnings in the namespace (all objects).', 'get-namespace-events', 'last', '8', 'tpl', $Tpl_warn_events, 'events', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
