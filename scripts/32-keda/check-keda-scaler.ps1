# =============================================================================
# check-keda-scaler.ps1 - Check one ScaledObject end to end - target, triggers, the HPA KEDA made, competing autoscalers and recent events.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : read-only
# Help      : .\check-keda-scaler.ps1 --help   (or check-keda-scaler.bat /?)
#
# Generated from registry/32-keda.yaml by tools/generate.py.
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
  check-keda-scaler  (version 1.0.0, category 32-keda)

PURPOSE
  Check one ScaledObject end to end - target, triggers, the HPA KEDA made,
  competing autoscalers and recent events.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  inspects the KEDA components and tells you PASS or FAIL for each thing it
  looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keda-scaler.sh --name VALUE [OPTIONS]
  Windows       check-keda-scaler.bat --name VALUE [OPTIONS]
  PowerShell    .\check-keda-scaler.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the ScaledObject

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
    ./check-keda-scaler.sh --namespace demo --name java-api-server
    ./check-keda-scaler.sh --namespace demo --name queue-worker --output json
  Windows
    check-keda-scaler.bat --namespace demo --name java-api-server
    check-keda-scaler.bat --namespace demo --name queue-worker --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get scaledobjects.keda.sh <name> -o go-template=<fields>
  kubectl get scaledobjects.keda.sh <name> -o name
  kubectl get deployment <target> -o name
  kubectl get horizontalpodautoscalers --selector=scaledobject.keda.sh/name=<name> -o name
  kubectl get horizontalpodautoscalers -o go-template=<fields>
  kubectl get pods --selector=app.kubernetes.io/name=<target> -o go-template=<fields>
  kubectl get events -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Typical reasons for 'not Ready': Prometheus address wrong or unreachable,
  a query that returns no number, a missing TriggerAuthentication or Secret,
  a wrong queue name.
  More replicas than the nodes can hold stay Pending: scaling the pods does
  not add nodes unless a cluster autoscaler does.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list scaledobjects
  get on the non-resource URL /version
  get, list deployment
  get, list horizontalpodautoscalers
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
  get-scaled-objects, get-keda-metrics, get-keda-logs, get-hpa,
  diagnose-keda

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
  https://keda.sh/docs/latest/concepts/scaling-deployments/
  https://keda.sh/docs/latest/reference/scaledobject-spec/
  https://keda.sh/docs/latest/scalers/
  https://learn.microsoft.com/azure/aks/keda-about
============================================================
'@
Initialize-Tk @{ Name = 'check-keda-scaler'; Purpose = 'Check one ScaledObject end to end - target, triggers, the HPA KEDA made, competing autoscalers and recent events.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the ScaledObject'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_cond_ready = (@'
{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_so_conditions = (@'
{{range .status.conditions}}{{.type}}={{.status}}{{with .reason}} ({{.}}){{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['target'] = Get-TkValueTry @('tpl', '{{.spec.scaleTargetRef.name}}', 'scaledobjects.keda.sh', "$($Opt['name'])")
    Invoke-TkReport @('KEDA scaler check')
    Invoke-TkField @('ScaledObject', "$($Opt['name'])")
    Invoke-TkField @('Target', "$($Opt['target'])")
    Invoke-TkCheck @('The ScaledObject exists', 'ok', '', '6', 'No ScaledObject with this name in the namespace.', 'get-scaled-objects create-scaled-object', 'kn', 'get', 'scaledobjects.keda.sh', "$($Opt['name'])", '-o', 'name')
    Invoke-TkCheck @('The target workload exists', 'ok', '', '6', 'The Deployment named in scaleTargetRef does not exist.', 'get-deployments', 'kn', 'get', 'deployment', "$($Opt['target'])", '-o', 'name')
    Invoke-TkCheck @('KEDA reports it Ready', 'eq', 'True', '15', 'Not Ready: KEDA cannot read a trigger or cannot find the target. The message is in the conditions below.', 'get-keda-logs describe-scaled-object', 'tpl', $Tpl_cond_ready, 'scaledobjects.keda.sh', "$($Opt['name'])")
    Invoke-TkCheck @('It is NOT running on its fallback', 'ne', 'True', '15', 'A trigger cannot be read: the fallback replica count is in force and the real load is unknown.', 'get-keda-logs query-prometheus', 'tpl', '{{range .status.conditions}}{{if eq .type "Fallback"}}{{.status}}{{end}}{{end}}', 'scaledobjects.keda.sh', "$($Opt['name'])")
    Invoke-TkShow @('Conditions', 'tpl', $Tpl_so_conditions, 'scaledobjects.keda.sh', "$($Opt['name'])")
    Invoke-TkShow @('Paused', 'tpl', '{{with .metadata.annotations}}{{with index . "autoscaling.keda.sh/paused-replicas"}}at {{.}} replicas{{end}}{{with index . "autoscaling.keda.sh/paused"}}yes{{end}}{{end}}', 'scaledobjects.keda.sh', "$($Opt['name'])")
    Invoke-TkWcheck @('KEDA made an HPA for it', 'nonempty', '', '6', 'No HPA named keda-hpa-NAME. That is normal while the workload is paused or the ScaledObject is not Ready.', 'get-hpa', 'kn', 'get', 'horizontalpodautoscalers', "--selector=scaledobject.keda.sh/name=$($Opt['name'])", '-o', 'name')
    Invoke-TkCheck @('No other HPA scales the same workload', 'empty', '', '17', 'A separate HPA targets the same Deployment. Two autoscalers fight: delete one of them.', 'delete-hpa get-hpa', 'tpl', "{{range .items}}{{`$keda := `"`"}}{{with .metadata.labels}}{{with index . `"scaledobject.keda.sh/name`"}}{{`$keda = .}}{{end}}{{end}}{{if and (eq .spec.scaleTargetRef.name `"$($Opt['target'])`") (not `$keda)}}{{.metadata.name}}{{`"\n`"}}{{end}}{{end}}", 'horizontalpodautoscalers')
    Invoke-TkWcheck @('The Deployment has no pods stuck Pending', 'empty', '', '20', 'KEDA asked for more replicas, but pods cannot be scheduled (not enough CPU or memory on the nodes, or a quota).', 'diagnose-pending-pod get-node-capacity', 'tpl', '{{range .items}}{{if eq .status.phase "Pending"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}', 'pods', "--selector=app.kubernetes.io/name=$($Opt['target'])")
    Invoke-TkWcheck @('No warning events for it', 'empty', '', '20', 'Warning events about this ScaledObject.', 'get-autoscaling-events', 'last', '10', 'tpl', "{{range .items}}{{if and (eq .type `"Warning`") (eq .involvedObject.name `"$($Opt['name'])`")}}{{.reason}}: {{.message}}{{`"\n`"}}{{end}}{{end}}", 'events')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
