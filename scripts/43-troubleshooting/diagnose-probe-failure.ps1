# =============================================================================
# diagnose-probe-failure.ps1 - Diagnose failing startup, readiness and liveness probes of a Deployment - configuration, events and port mismatches.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-probe-failure.ps1 --help   (or diagnose-probe-failure.bat /?)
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
  diagnose-probe-failure  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose failing startup, readiness and liveness probes of a Deployment -
  configuration, events and port mismatches.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-probe-failure.sh --deployment VALUE [OPTIONS]
  Windows       diagnose-probe-failure.bat --deployment VALUE [OPTIONS]
  PowerShell    .\diagnose-probe-failure.ps1 --deployment VALUE [OPTIONS]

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
    ./diagnose-probe-failure.sh --namespace demo --deployment java-api-server
  Windows
    diagnose-probe-failure.bat --namespace demo --deployment java-api-server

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
  Reading the events: 'HTTP probe failed with statuscode: 404' - wrong path.
  'connection refused' - wrong port, or not listening yet. 'context deadline
  exceeded' - the answer took longer than timeoutSeconds.
  The toolkit's Java applications serve health on the MANAGEMENT port 8081:
  /actuator/health/readiness and /actuator/health/liveness. A probe against
  port 8080 gets 404.
  With Istio the kubelet's HTTP probes are redirected through the sidecar
  automatically; no special setting is needed.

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
  check-deployment-readiness, check-deployment-liveness, get-pod-probes,
  check-java-readiness, diagnose-java-startup, diagnose-crashloop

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
Initialize-Tk @{ Name = 'diagnose-probe-failure'; Purpose = 'Diagnose failing startup, readiness and liveness probes of a Deployment - configuration, events and port mismatches.'; Deps = 'kubectl' } $TkHelp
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

$Tpl_probes = (@'
{{range .spec.template.spec.containers}}{{.name}}:{{with .startupProbe}} startup {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (up to {{.failureThreshold}} x {{.periodSeconds}}s);{{end}}{{with .readinessProbe}} readiness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}};{{end}}{{with .livenessProbe}} liveness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (initial delay {{.initialDelaySeconds}}s){{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_ports_of = (@'
{{range .spec.template.spec.containers}}{{$c := .name}}{{range .ports}}{{$c}}: {{.name}} {{.containerPort}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_no_readiness = (@'
{{range .spec.template.spec.containers}}{{if not .readinessProbe}}{{.name}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_restarts = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$n}}/{{.name}}: {{.restartCount}} restarts{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['sel'] = Get-TkValueTry @('tpl', $Tpl_selector_of, 'deployment', "$($Opt['deployment'])")
    if (-not $Opt['sel']) {
        Invoke-TkFail @('6', "Deployment $($Opt['deployment']) was not found in namespace $(Get-TkVal 'NS') (or it has no label selector).")
    }
    Invoke-TkReport @('Probe diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Deployment', "$($Opt['deployment'])")
    Invoke-TkEvidence @('Configured probes', 'tpl', $Tpl_probes, 'deployment', "$($Opt['deployment'])")
    Invoke-TkEvidence @('Container ports', 'tpl', $Tpl_ports_of, 'deployment', "$($Opt['deployment'])")
    Invoke-TkWcheck @('Every container has a readiness probe', 'empty', '', '20', 'No readiness probe: traffic arrives before the application can answer.', 'check-deployment-readiness', 'tpl', $Tpl_no_readiness, 'deployment', "$($Opt['deployment'])")
    Invoke-TkCheck @('Every running container is ready', 'empty', '', '15', 'The readiness probe fails: the application is still starting, the path or port is wrong, or the application is unhealthy (for Spring Boot: a dependency such as the database is down).', 'check-java-readiness get-pod-logs', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.containerStatuses}}{{if not .ready}}{{$n}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkCheck @('No ''Unhealthy'' events', 'empty', '', '15', 'The kubelet''s own words: which probe failed and what it got back (HTTP status, connection refused, timeout).', 'get-pod-events', 'last', '8', 'grep', 'Unhealthy', 'tpl', $Tpl_warn_events, 'events', '--sort-by=.lastTimestamp')
    Invoke-TkWcheck @('No container was restarted often', 'empty', '', '20', 'Frequent restarts with ''Unhealthy'' events point at the LIVENESS probe killing the container.', 'diagnose-crashloop', 'tpl', $Tpl_restarts, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
