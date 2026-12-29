# =============================================================================
# generate-deployment-report.ps1 - Write a report of one Deployment - specification summary, rollout, pods, Service, autoscaler and events.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : .\generate-deployment-report.ps1 --help   (or generate-deployment-report.bat /?)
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
  generate-deployment-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a report of one Deployment - specification summary, rollout, pods,
  Service, autoscaler and events.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-deployment-report.sh --deployment VALUE [OPTIONS]
  Windows       generate-deployment-report.bat --deployment VALUE [OPTIONS]
  PowerShell    .\generate-deployment-report.ps1 --deployment VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --deployment VALUE    Deployment to describe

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
    ./generate-deployment-report.sh --namespace demo --deployment java-api-server --output-file ./reports/java-api-server.md
    ./generate-deployment-report.sh --namespace demo --deployment java-api-server --output json
  Windows
    generate-deployment-report.bat --namespace demo --deployment java-api-server --output-file .\reports/java-api-server.md
    generate-deployment-report.bat --namespace demo --deployment java-api-server --output json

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
  kubectl get horizontalpodautoscalers -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  Environment variables are not listed: they can hold credentials. Read them
  on purpose with get-deployment-yaml.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  get on the non-resource URL /version
  get, list pods
  get, list horizontalpodautoscalers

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
  get-deployment-status, diagnose-deployment, describe-deployment,
  generate-pod-report, generate-namespace-report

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
Initialize-Tk @{ Name = 'generate-deployment-report'; Purpose = 'Write a report of one Deployment - specification summary, rollout, pods, Service, autoscaler and events.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'deployment' 'value' '' 'k8sname' 1 'Deployment to describe'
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

$Tpl_ready_of = (@'
{{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}
'@) -replace "`r", ''

$Tpl_images_of = (@'
{{range .spec.template.spec.containers}}{{.name}}={{.image}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_conditions = (@'
{{range .status.conditions}}{{.type}}={{.status}}{{with .reason}} ({{.}}){{end}}{{with .message}}: {{printf "%.160s" .}}{{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_pod_states = (@'
{{range .items}}{{.metadata.name}}: {{.status.phase}}{{range .status.containerStatuses}} [{{.name}} ready={{.ready}} restarts={{.restartCount}}{{if .state.waiting}} waiting={{.state.waiting.reason}}{{end}}{{if .state.terminated}} terminated={{.state.terminated.reason}}{{end}}]{{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['sel'] = Get-TkValueTry @('tpl', $Tpl_selector_of, 'deployment', "$($Opt['deployment'])")
    if (-not $Opt['sel']) {
        Invoke-TkFail @('6', "Deployment $($Opt['deployment']) was not found in namespace $(Get-TkVal 'NS') (or it has no label selector).")
    }
    Invoke-TkReport @('Deployment report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Deployment', "$($Opt['deployment'])")
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkShow @('Replicas (ready / wanted)', 'tpl', $Tpl_ready_of, 'deployment', "$($Opt['deployment'])")
    Invoke-TkShow @('Strategy', 'tpl', '{{.spec.strategy.type}}{{with .spec.strategy.rollingUpdate}} (max unavailable {{.maxUnavailable}}, max surge {{.maxSurge}}){{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkShow @('Revision', 'tpl', '{{with .metadata.annotations}}{{index . "deployment.kubernetes.io/revision"}}{{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkShow @('Service account', 'tpl', '{{or .spec.template.spec.serviceAccountName "default"}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkEvidence @('Images', 'tpl', $Tpl_images_of, 'deployment', "$($Opt['deployment'])")
    Invoke-TkEvidence @('Resources (container: cpu request/limit, memory request/limit)', 'tpl', '{{range .spec.template.spec.containers}}{{.name}}: cpu {{with .resources.requests}}{{with .cpu}}{{.}}{{end}}{{end}}/{{with .resources.limits}}{{with .cpu}}{{.}}{{end}}{{end}}, memory {{with .resources.requests}}{{with .memory}}{{.}}{{end}}{{end}}/{{with .resources.limits}}{{with .memory}}{{.}}{{end}}{{end}}{{"\n"}}{{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkEvidence @('Ports', 'tpl', '{{range .spec.template.spec.containers}}{{$c := .name}}{{range .ports}}{{$c}}: {{.name}} {{.containerPort}}{{"\n"}}{{end}}{{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkEvidence @('Conditions', 'tpl', $Tpl_conditions, 'deployment', "$($Opt['deployment'])")
    Invoke-TkEvidence @('Pods', 'tpl', $Tpl_pod_states, 'pods', "--selector=$($Opt['sel'])")
    Invoke-TkEvidence @('Autoscalers that target it', 'tpl', "{{range .items}}{{if eq .spec.scaleTargetRef.name `"$($Opt['deployment'])`"}}{{.metadata.name}}: {{.spec.minReplicas}}-{{.spec.maxReplicas}}, now {{.status.currentReplicas}}{{`"\n`"}}{{end}}{{end}}", 'horizontalpodautoscalers')
    Invoke-TkCheck @('All wanted replicas are ready', 'empty', '', '15', 'Fewer replicas are ready than wanted.', 'diagnose-deployment', 'tpl', '{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}ready {{or .status.readyReplicas 0}} of {{.spec.replicas}}{{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkWcheck @('Every container has resource requests', 'empty', '', '20', 'Containers without CPU or memory requests: the scheduler and the autoscaler work blind.', 'check-deployment-resources', 'tpl', '{{range .spec.template.spec.containers}}{{$c := .name}}{{$has := false}}{{with .resources.requests}}{{if and .cpu .memory}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{$c}}{{"\n"}}{{end}}{{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkWcheck @('Every container has a readiness probe', 'empty', '', '20', 'Containers without a readiness probe.', 'check-deployment-readiness', 'tpl', '{{range .spec.template.spec.containers}}{{if not .readinessProbe}}{{.name}}{{"\n"}}{{end}}{{end}}', 'deployment', "$($Opt['deployment'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
