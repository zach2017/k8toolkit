# =============================================================================
# diagnose-java-startup.ps1 - Diagnose a Java (Spring Boot) Deployment that does not start - crashes, memory, probes, missing configuration and Secrets.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-java-startup.ps1 --help   (or diagnose-java-startup.bat /?)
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
  diagnose-java-startup  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose a Java (Spring Boot) Deployment that does not start - crashes,
  memory, probes, missing configuration and Secrets.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-java-startup.sh --deployment VALUE [OPTIONS]
  Windows       diagnose-java-startup.bat --deployment VALUE [OPTIONS]
  PowerShell    .\diagnose-java-startup.ps1 --deployment VALUE [OPTIONS]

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
    ./diagnose-java-startup.sh --namespace demo --deployment java-api-server
    ./diagnose-java-startup.sh --namespace demo --deployment java-web-client --output markdown
  Windows
    diagnose-java-startup.bat --namespace demo --deployment java-api-server
    diagnose-java-startup.bat --namespace demo --deployment java-web-client --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <deployment> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>
  kubectl get events --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Typical first error lines and what they mean are listed in
  docs/34-Common-Errors.md (for example 'Unable to resolve the Configuration
  with the provided Issuer': the application cannot reach or does not trust
  Keycloak's address).
  With a sidecar the application must wait until the proxy is up; the
  toolkit sets holdApplicationUntilProxyStarts for that.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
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
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-java-logs, get-previous-logs, check-java-health, check-java-readiness,
  diagnose-probe-failure, diagnose-oom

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
Initialize-Tk @{ Name = 'diagnose-java-startup'; Purpose = 'Diagnose a Java (Spring Boot) Deployment that does not start - crashes, memory, probes, missing configuration and Secrets.'; Deps = 'kubectl' } $TkHelp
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

$Tpl_imagepull = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_waiting = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}} (init): {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_crashloop = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .state.waiting}}{{if eq .reason "CrashLoopBackOff"}}{{$n}}/{{$c}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_last_term = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{$n}}/{{$c}}: {{.reason}}, exit code {{.exitCode}}, at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_oom = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{with .state.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_mem_limits = (@'
{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{$n}}/{{.name}}: request {{with .resources.requests}}{{with .memory}}{{.}}{{end}}{{end}} limit {{with .resources.limits}}{{with .memory}}{{.}}{{end}}{{end}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_probes = (@'
{{range .spec.template.spec.containers}}{{.name}}:{{with .startupProbe}} startup {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (up to {{.failureThreshold}} x {{.periodSeconds}}s);{{end}}{{with .readinessProbe}} readiness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}};{{end}}{{with .livenessProbe}} liveness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (initial delay {{.initialDelaySeconds}}s){{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['sel'] = Get-TkValueTry @('tpl', $Tpl_selector_of, 'deployment', "$($Opt['deployment'])")
    if (-not $Opt['sel']) {
        Invoke-TkFail @('6', "Deployment $($Opt['deployment']) was not found in namespace $(Get-TkVal 'NS') (or it has no label selector).")
    }
    Invoke-TkReport @('Java start-up diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Deployment', "$($Opt['deployment'])")
    Invoke-TkCheck @('The image can be downloaded', 'empty', '', '15', 'The image cannot be pulled.', 'diagnose-image-pull load-java-image-kind', 'tpl', $Tpl_imagepull, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkCheck @('Configuration and Secrets the pod refers to exist', 'empty', '', '15', 'CreateContainerConfigError: a ConfigMap, Secret or key named in the pod does not exist - for the toolkit''s applications typically the client secret NAME-oidc or a TLS Secret.', 'sync-keycloak-client-secret check-secret-exists get-pod-events', 'grep', 'CreateContainerConfigError', 'tpl', $Tpl_waiting, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkCheck @('The application does not crash at start', 'empty', '', '15', 'The JVM exits during start-up. The first ''ERROR'' or ''Caused by:'' in the previous log names the reason - very often an unreachable issuer address, a bad property, or a port already in use.', 'get-previous-logs get-java-logs', 'tpl', $Tpl_crashloop, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkEvidence @('How containers last ended', 'tpl', $Tpl_last_term, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkCheck @('No container was killed for memory', 'empty', '', '15', 'The memory limit is too small for the JVM plus its non-heap memory.', 'diagnose-oom', 'tpl', $Tpl_oom, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkEvidence @('Memory requests and limits', 'tpl', $Tpl_mem_limits, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkEvidence @('Probes', 'tpl', $Tpl_probes, 'deployment', "$($Opt['deployment'])")
    Invoke-TkWcheck @('A startup probe protects the slow start', 'empty', '', '20', 'No startup probe. A JVM that needs 30 to 60 seconds can be killed by its liveness probe before it is up.', 'diagnose-probe-failure', 'tpl', '{{range .spec.template.spec.containers}}{{if and .livenessProbe (not .startupProbe)}}{{.name}}{{"\n"}}{{end}}{{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkCheck @('Every running container is ready', 'empty', '', '15', 'The application runs but reports ''not ready'' (/actuator/health/readiness on port 8081): it waits for something - Keycloak, another service, a database.', 'check-java-readiness check-java-health', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.containerStatuses}}{{if not .ready}}{{$n}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkWcheck @('No ''Unhealthy'' events', 'empty', '', '20', 'What the kubelet got back from the probes.', 'get-pod-events', 'last', '6', 'grep', 'Unhealthy', 'tpl', $Tpl_warn_events, 'events', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
