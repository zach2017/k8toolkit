# =============================================================================
# generate-scaling-report.ps1 - Write a report of the autoscaling set-up and recent scaling activity of a namespace.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : read-only
# Help      : .\generate-scaling-report.ps1 --help   (or generate-scaling-report.bat /?)
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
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
  generate-scaling-report  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Write a report of the autoscaling set-up and recent scaling activity of a
  namespace.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script collects information about
  the autoscaling rules and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-scaling-report.sh [OPTIONS]
  Windows       generate-scaling-report.bat [OPTIONS]
  PowerShell    .\generate-scaling-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: markdown, html, text, json, yaml, csv
                        (default: profile value, else markdown)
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
    ./generate-scaling-report.sh --namespace demo --output markdown --output-file ./reports/scaling-demo.md
    ./generate-scaling-report.sh --namespace demo --output html --output-file ./reports/scaling-demo.html
  Windows
    generate-scaling-report.bat --namespace demo --output markdown --output-file .\reports/scaling-demo.md
    generate-scaling-report.bat --namespace demo --output html --output-file .\reports/scaling-demo.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments -o go-template=<fields>
  kubectl get horizontalpodautoscalers -o go-template=<fields>
  kubectl get customresourcedefinition scaledobjects.keda.sh -o name
  kubectl get scaledobjects.keda.sh -o go-template=<fields>
  kubectl get horizontalpodautoscalers,scaledobjects.keda.sh -o go-template=<fields>
  kubectl get events --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Events are kept for about an hour, so run the report soon after a test.
  An HPA named keda-hpa-NAME belongs to a ScaledObject and is not counted as
  a second autoscaler.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
  get, list horizontalpodautoscalers
  get, list customresourcedefinition
  get, list scaledobjects
  get, list horizontalpodautoscalers,scaledobjects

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
  get-hpa, get-scaled-objects, get-autoscaling-events, check-scaling-target,
  generate-keda-report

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
  docs/26-KEDA-Autoscaling.md
  https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
  https://keda.sh/docs/latest/concepts/scaling-deployments/
============================================================
'@
Initialize-Tk @{ Name = 'generate-scaling-report'; Purpose = 'Write a report of the autoscaling set-up and recent scaling activity of a namespace.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:markdown,html,text,json,yaml,csv' 0 'Output format: markdown, html, text, json, yaml, csv (default: profile value, else markdown)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Autoscaling report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkStat @('HorizontalPodAutoscalers', 'hpas', 'count', 'kn', 'get', 'horizontalpodautoscalers', '-o', 'name')
    Invoke-TkEvidence @('Deployments (name, wanted, ready)', 'tpl', '{{range .items}}{{.metadata.name}}  wanted={{.spec.replicas}}  ready={{or .status.readyReplicas 0}}{{"\n"}}{{end}}', 'deployments')
    Invoke-TkEvidence @('HPAs (name, target, current/desired, min-max, made by)', 'tpl', '{{range .items}}{{.metadata.name}}  {{.spec.scaleTargetRef.name}}  {{.status.currentReplicas}}/{{.status.desiredReplicas}}  {{.spec.minReplicas}}-{{.spec.maxReplicas}}  {{with .metadata.labels}}{{with index . "scaledobject.keda.sh/name"}}KEDA{{end}}{{end}}{{"\n"}}{{end}}', 'horizontalpodautoscalers')
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'scaledobjects.keda.sh', '-o', 'name'))) {
        Invoke-TkStat @('KEDA ScaledObjects', 'scaledObjects', 'count', 'kn', 'get', 'scaledobjects.keda.sh', '-o', 'name')
        Invoke-TkEvidence @('ScaledObjects (name, target, min-max, triggers, ready, active)', 'tpl', '{{range .items}}{{.metadata.name}}  {{.spec.scaleTargetRef.name}}  {{or .spec.minReplicaCount 0}}-{{.spec.maxReplicaCount}}  {{range .spec.triggers}}{{.type}} {{end}} {{range .status.conditions}}{{if eq .type "Ready"}}ready={{.status}}{{end}}{{if eq .type "Active"}} active={{.status}}{{end}}{{end}}{{"\n"}}{{end}}', 'scaledobjects.keda.sh')
        Invoke-TkCheck @('No workload is ruled by two autoscalers', 'empty', '', '17', 'A separate HPA and a KEDA ScaledObject scale the same workload. They fight each other: keep one.', 'check-scaling-target delete-hpa', 'tpl', '{{range $h := .items}}{{if eq $h.kind "HorizontalPodAutoscaler"}}{{$keda := ""}}{{with $h.metadata.labels}}{{with index . "scaledobject.keda.sh/name"}}{{$keda = .}}{{end}}{{end}}{{if not $keda}}{{range $s := $.items}}{{if and (eq $s.kind "ScaledObject") (eq $s.spec.scaleTargetRef.name $h.spec.scaleTargetRef.name)}}{{$h.spec.scaleTargetRef.name}}: HPA {{$h.metadata.name}} and ScaledObject {{$s.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}{{end}}', 'horizontalpodautoscalers,scaledobjects.keda.sh')
    } else {
        Invoke-TkSkip @('KEDA ScaledObjects', 'KEDA is not installed in this cluster (no ScaledObject CRD).')
    }
    Invoke-TkEvidence @('Scaling events (time, object, reason, message)', 'last', '30', 'tpl', '{{range .items}}{{if or (eq .involvedObject.kind "HorizontalPodAutoscaler") (eq .involvedObject.kind "ScaledObject") (eq .reason "ScalingReplicaSet")}}{{.lastTimestamp}}  {{.involvedObject.kind}}/{{.involvedObject.name}}  {{.reason}}: {{.message}}{{"\n"}}{{end}}{{end}}', 'events', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
