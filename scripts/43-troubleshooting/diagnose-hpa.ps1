# =============================================================================
# diagnose-hpa.ps1 - Diagnose one HorizontalPodAutoscaler - can it read its metrics, may it scale, is it at a limit?
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-hpa.ps1 --help   (or diagnose-hpa.bat /?)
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
  diagnose-hpa  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose one HorizontalPodAutoscaler - can it read its metrics, may it
  scale, is it at a limit?

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-hpa.sh --name VALUE [OPTIONS]
  Windows       diagnose-hpa.bat --name VALUE [OPTIONS]
  PowerShell    .\diagnose-hpa.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the HorizontalPodAutoscaler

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
    ./diagnose-hpa.sh --namespace demo --name grocery-api
    ./diagnose-hpa.sh --namespace demo --name keda-hpa-java-api-server
  Windows
    diagnose-hpa.bat --namespace demo --name grocery-api
    diagnose-hpa.bat --namespace demo --name keda-hpa-java-api-server

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get horizontalpodautoscaler <name> -o go-template=<fields>
  kubectl get horizontalpodautoscaler <name> -o name
  kubectl get deployment <target> -o name
  kubectl get deployment <target> -o go-template=<fields>
  kubectl get events --field-selector=involvedObject.name=<name>,type=Warning -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Scale-down is slow on purpose: by default an HPA waits five minutes of
  lower load (the stabilization window).
  An HPA named keda-hpa-NAME belongs to a ScaledObject: change the
  ScaledObject, not the HPA.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list horizontalpodautoscaler
  get on the non-resource URL /version
  get, list deployment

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
  get-hpa, describe-hpa, check-scaling-target, check-metrics-api,
  diagnose-keda, get-autoscaling-events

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
Initialize-Tk @{ Name = 'diagnose-hpa'; Purpose = 'Diagnose one HorizontalPodAutoscaler - can it read its metrics, may it scale, is it at a limit?'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the HorizontalPodAutoscaler'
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
    $Opt['target'] = Get-TkValueTry @('tpl', '{{.spec.scaleTargetRef.name}}', 'horizontalpodautoscaler', "$($Opt['name'])")
    Invoke-TkReport @('HPA diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('HPA', "$($Opt['name'])")
    Invoke-TkField @('Target', "$($Opt['target'])")
    Invoke-TkCheck @('The HPA exists', 'ok', '', '6', 'No HPA with this name. HPAs that KEDA makes are called keda-hpa-NAME.', 'get-hpa', 'kn', 'get', 'horizontalpodautoscaler', "$($Opt['name'])", '-o', 'name')
    Invoke-TkShow @('Replicas (current / desired / min / max)', 'tpl', '{{.status.currentReplicas}} / {{.status.desiredReplicas}} / {{.spec.minReplicas}} / {{.spec.maxReplicas}}', 'horizontalpodautoscaler', "$($Opt['name'])")
    Invoke-TkEvidence @('Conditions', 'tpl', $Tpl_cond, 'horizontalpodautoscaler', "$($Opt['name'])")
    Invoke-TkCheck @('It can read its metrics (ScalingActive)', 'ne', 'False', '15', 'The HPA cannot compute a value. FailedGetResourceMetric: the metrics API is missing or the pods have no resource REQUESTS. FailedGetExternalMetric: KEDA''s trigger fails. ScalingDisabled: the target has 0 replicas.', 'check-metrics-api check-scaling-target check-keda-scaler', 'tpl', '{{range .status.conditions}}{{if eq .type "ScalingActive"}}{{.status}}{{end}}{{end}}', 'horizontalpodautoscaler', "$($Opt['name'])")
    Invoke-TkCheck @('It may change the replica count (AbleToScale)', 'ne', 'False', '15', 'The HPA cannot update its target: the target does not exist, or a rollout is in the way.', 'get-deployments describe-hpa', 'tpl', '{{range .status.conditions}}{{if eq .type "AbleToScale"}}{{.status}}{{end}}{{end}}', 'horizontalpodautoscaler', "$($Opt['name'])")
    Invoke-TkWcheck @('It is not held at its minimum or maximum (ScalingLimited)', 'ne', 'True', '20', 'The HPA wants more (or fewer) replicas than its limits allow. At the maximum under load: raise maxReplicas or the pods'' capacity.', 'update-hpa update-scaled-object', 'tpl', '{{range .status.conditions}}{{if eq .type "ScalingLimited"}}{{.status}}{{end}}{{end}}', 'horizontalpodautoscaler', "$($Opt['name'])")
    Invoke-TkCheck @('The target exists', 'ok', '', '6', 'The workload named in scaleTargetRef does not exist.', 'get-deployments', 'kn', 'get', 'deployment', "$($Opt['target'])", '-o', 'name')
    Invoke-TkWcheck @('Every container of the target has a CPU request', 'empty', '', '20', 'Without requests a utilization target cannot be computed.', 'check-deployment-resources', 'tpl', '{{range .spec.template.spec.containers}}{{$c := .name}}{{$has := false}}{{with .resources.requests}}{{with .cpu}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{$c}}{{"\n"}}{{end}}{{end}}', 'deployment', "$($Opt['target'])")
    Invoke-TkWcheck @('No warning events for the HPA', 'empty', '', '20', 'The HPA controller''s own messages.', 'get-autoscaling-events', 'last', '8', 'tpl', $Tpl_warn_events, 'events', "--field-selector=involvedObject.name=$($Opt['name']),type=Warning")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
