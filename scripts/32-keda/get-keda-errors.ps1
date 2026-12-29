# =============================================================================
# get-keda-errors.ps1 - Collect signs of trouble in KEDA - unready components, failing ScaledObjects, warning events and error lines in the operator log.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : read-only
# Help      : .\get-keda-errors.ps1 --help   (or get-keda-errors.bat /?)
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
  get-keda-errors  (version 1.0.0, category 32-keda)

PURPOSE
  Collect signs of trouble in KEDA - unready components, failing
  ScaledObjects, warning events and error lines in the operator log.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  reads the current KEDA components and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current KEDA components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keda-errors.sh [OPTIONS]
  Windows       get-keda-errors.bat [OPTIONS]
  PowerShell    .\get-keda-errors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --since VALUE         How far back to look [default: 30m]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEDA_NAMESPACE)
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
    ./get-keda-errors.sh --namespace demo
    ./get-keda-errors.sh --namespace demo --output json
  Windows
    get-keda-errors.bat --namespace demo
    get-keda-errors.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods -o go-template=<fields>
  kubectl get scaledobjects.keda.sh --all-namespaces -o go-template=<fields>
  kubectl get events --all-namespaces -o go-template=<fields>
  kubectl logs --selector=app=keda-operator --since=<since> --tail=3000

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A trigger that cannot be read is NOT the same as zero load. KEDA then
  keeps the fallback replica count (when configured) and marks the
  ScaledObject with the condition Fallback.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list scaledobjects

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
  get-keda-status, check-keda-scaler, get-keda-logs, get-autoscaling-events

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
Initialize-Tk @{ Name = 'get-keda-errors'; Purpose = 'Collect signs of trouble in KEDA - unready components, failing ScaledObjects, warning events and error lines in the operator log.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'since' 'value' '30m' 'duration' 0 'How far back to look'
Add-TkArg 'namespace' 'value' '@CFG:KEDA_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEDA_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('KEDA errors')
    Invoke-TkField @('Namespace of KEDA', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Period', "last $($Opt['since'])")
    Invoke-TkCheck @('Every KEDA pod is ready', 'empty', '', '15', 'KEDA pods that are not ready.', 'get-keda-status describe-pod', 'tpl', $Tpl_not_ready_pods, 'pods')
    Invoke-TkWcheck @('Every ScaledObject is Ready', 'empty', '', '20', 'ScaledObjects that are not Ready.', 'check-keda-scaler', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}: {{.reason}} {{.message}}{{"\n"}}{{end}}{{end}}{{end}}', 'scaledobjects.keda.sh', '--all-namespaces')
    Invoke-TkWcheck @('No ScaledObject is running on its fallback', 'empty', '', '20', 'KEDA cannot read these triggers and holds the fallback replica count instead. The load is UNKNOWN, not zero.', 'check-keda-scaler query-prometheus', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Fallback") (eq .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}', 'scaledobjects.keda.sh', '--all-namespaces')
    Invoke-TkWcheck @('No warning events from KEDA in the cluster', 'empty', '', '20', 'Warning events about ScaledObjects.', 'get-autoscaling-events', 'last', '15', 'ctpl', '{{range .items}}{{if and (eq .type "Warning") (eq .involvedObject.kind "ScaledObject")}}{{.involvedObject.namespace}}/{{.involvedObject.name}}: {{.reason}}: {{.message}}{{"\n"}}{{end}}{{end}}', 'events', '--all-namespaces')
    Invoke-TkWcheck @('No error lines in the operator log', 'empty', '', '20', 'The operator logged errors.', 'get-keda-logs', 'last', '15', 'grep', '(error|ERROR)', 'kn', 'logs', '--selector=app=keda-operator', "--since=$($Opt['since'])", '--tail=3000')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
