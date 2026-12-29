# =============================================================================
# diagnose-keda.ps1 - Diagnose KEDA autoscaling in a namespace - KEDA's own health, failing triggers, fallbacks and competing autoscalers.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-keda.ps1 --help   (or diagnose-keda.bat /?)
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
  diagnose-keda  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose KEDA autoscaling in a namespace - KEDA's own health, failing
  triggers, fallbacks and competing autoscalers.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-keda.sh [OPTIONS]
  Windows       diagnose-keda.bat [OPTIONS]
  PowerShell    .\diagnose-keda.ps1 [OPTIONS]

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
    ./diagnose-keda.sh --namespace demo
    ./diagnose-keda.sh --namespace demo --output markdown
  Windows
    diagnose-keda.bat --namespace demo
    diagnose-keda.bat --namespace demo --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get customresourcedefinition scaledobjects.keda.sh -o name
  kubectl get deployments --all-namespaces --selector=app=keda-operator -o go-template=<fields>
  kubectl get apiservice v1beta1.external.metrics.k8s.io -o go-template=<fields>
  kubectl get scaledobjects.keda.sh -o go-template=<fields>
  kubectl get horizontalpodautoscalers,scaledobjects.keda.sh -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Not scaling UP: is the trigger above its threshold (get-keda-metrics)? Not
  scaling to ZERO: is any trigger still active, has the cooldown passed, is
  minReplicaCount 0? CPU and memory triggers can never reach zero.
  On AKS with the KEDA add-on the operator runs in kube-system and is
  managed by Azure.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list customresourcedefinition
  get, list deployments
  get, list apiservice
  get, list scaledobjects
  get, list horizontalpodautoscalers,scaledobjects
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
  get-keda-status, get-keda-errors, check-keda-scaler, get-keda-metrics,
  diagnose-hpa, check-keda-metrics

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
Initialize-Tk @{ Name = 'diagnose-keda'; Purpose = 'Diagnose KEDA autoscaling in a namespace - KEDA''s own health, failing triggers, fallbacks and competing autoscalers.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_unscheduled = (@'
{{range .items}}{{if eq .status.phase "Pending"}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "PodScheduled") (eq .status "False")}}{{$n}}: {{printf "%.300s" .message}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('KEDA diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkShow @('KEDA installation', 'fn', 'tk_component_state', 'keda')
    Invoke-TkCheck @('The ScaledObject CRD is installed', 'ok', '', '6', 'KEDA is not installed.', 'install-keda detect-keda-installation', 'k', 'get', 'customresourcedefinition', 'scaledobjects.keda.sh', '-o', 'name')
    Invoke-TkCheck @('The KEDA operator is ready', 'match', '^[1-9]', '15', 'No operator replica is ready: nothing is scaled, and workloads at zero stay at zero.', 'get-keda-operator-status get-keda-logs', 'ctpl', '{{range .items}}{{or .status.readyReplicas 0}}{{"\n"}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=keda-operator')
    Invoke-TkCheck @('The external metrics API is available', 'eq', 'True', '15', 'KEDA''s metrics server does not answer: the HPAs that KEDA created show ''unknown''.', 'get-keda-metrics-server check-metrics-api', 'ctpl', '{{range .status.conditions}}{{if eq .type "Available"}}{{.status}}{{end}}{{end}}', 'apiservice', 'v1beta1.external.metrics.k8s.io')
    Invoke-TkCheck @('Every ScaledObject is Ready', 'empty', '', '15', 'KEDA cannot use these: a trigger cannot be read, or the target workload does not exist. The message is KEDA''s own.', 'check-keda-scaler get-keda-logs', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}: {{.reason}} {{printf "%.200s" .message}}{{"\n"}}{{end}}{{end}}{{end}}', 'scaledobjects.keda.sh')
    Invoke-TkCheck @('No ScaledObject is on its fallback', 'empty', '', '15', 'A trigger cannot be read; KEDA holds the fallback replica count. The real load is UNKNOWN, not low.', 'check-keda-scaler query-prometheus', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Fallback") (eq .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}', 'scaledobjects.keda.sh')
    Invoke-TkCheck @('No workload has a ScaledObject AND a separate HPA', 'empty', '', '17', 'Two autoscalers on one workload overrule each other.', 'check-scaling-target delete-hpa', 'tpl', '{{range $h := .items}}{{if eq $h.kind "HorizontalPodAutoscaler"}}{{$keda := ""}}{{with $h.metadata.labels}}{{with index . "scaledobject.keda.sh/name"}}{{$keda = .}}{{end}}{{end}}{{if not $keda}}{{range $s := $.items}}{{if and (eq $s.kind "ScaledObject") (eq $s.spec.scaleTargetRef.name $h.spec.scaleTargetRef.name)}}{{$h.spec.scaleTargetRef.name}}: HPA {{$h.metadata.name}} and ScaledObject {{$s.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}{{end}}', 'horizontalpodautoscalers,scaledobjects.keda.sh')
    Invoke-TkWcheck @('No ScaledObject is paused', 'empty', '', '20', 'Paused ScaledObjects do not scale (that may be intended).', 'resume-scaled-object', 'tpl', '{{range .items}}{{$n := .metadata.name}}{{with .metadata.annotations}}{{if or (index . "autoscaling.keda.sh/paused") (index . "autoscaling.keda.sh/paused-replicas")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}', 'scaledobjects.keda.sh')
    Invoke-TkWcheck @('No pod waits for a node', 'empty', '', '20', 'KEDA asked for more replicas, but the cluster has no room for them.', 'diagnose-pending-pod', 'tpl', $Tpl_unscheduled, 'pods')
    Invoke-TkWcheck @('No warning events about scaling', 'empty', '', '20', 'KEDA''s and the HPA controller''s recent warnings.', 'get-autoscaling-events', 'last', '8', 'grep', '(ScaledObject|HorizontalPodAutoscaler|KEDA|FailedGet)', 'tpl', $Tpl_warn_events, 'events', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
