# =============================================================================
# generate-pod-report.ps1 - Write a report of one pod - containers, images, state, restarts, resources, conditions and events.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : .\generate-pod-report.ps1 --help   (or generate-pod-report.bat /?)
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
  generate-pod-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a report of one pod - containers, images, state, restarts,
  resources, conditions and events.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-pod-report.sh --pod VALUE [OPTIONS]
  Windows       generate-pod-report.bat --pod VALUE [OPTIONS]
  PowerShell    .\generate-pod-report.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod to describe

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
    ./generate-pod-report.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde --output-file ./reports/pod.md
  Windows
    generate-pod-report.bat --namespace demo --pod java-api-server-7d9c8b6f5d-abcde --output-file .\reports/pod.md

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <pod> -o name
  kubectl get pod <pod> -o jsonpath={.status.phase}
  kubectl get pod <pod> -o jsonpath={.spec.nodeName}
  kubectl get pod <pod> -o jsonpath={.status.podIP}
  kubectl get pod <pod> -o jsonpath={.status.startTime}
  kubectl get pod <pod> -o jsonpath={.spec.serviceAccountName}
  kubectl get pod <pod> -o jsonpath={.status.qosClass}
  kubectl get pod <pod> -o go-template=<fields>
  kubectl get events --field-selector=involvedObject.name=<pod>,type=Warning -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  Environment variables and mounted Secret contents are not shown - only the
  NAMES of the Secrets a pod mounts.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod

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
  get-pod-status, diagnose-pod, describe-pod, generate-deployment-report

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
Initialize-Tk @{ Name = 'generate-pod-report'; Purpose = 'Write a report of one pod - containers, images, state, restarts, resources, conditions and events.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod to describe'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_conditions = (@'
{{range .status.conditions}}{{.type}}={{.status}}{{with .reason}} ({{.}}){{end}}{{with .message}}: {{printf "%.160s" .}}{{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Pod report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Pod', "$($Opt['pod'])")
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkCheck @('The pod exists', 'ok', '', '6', 'No such pod.', 'get-pods', 'kn', 'get', 'pod', "$($Opt['pod'])", '-o', 'name')
    Invoke-TkShow @('Phase', 'kn', 'get', 'pod', "$($Opt['pod'])", '-o', 'jsonpath={.status.phase}')
    Invoke-TkShow @('Node', 'kn', 'get', 'pod', "$($Opt['pod'])", '-o', 'jsonpath={.spec.nodeName}')
    Invoke-TkShow @('Pod IP', 'kn', 'get', 'pod', "$($Opt['pod'])", '-o', 'jsonpath={.status.podIP}')
    Invoke-TkShow @('Started', 'kn', 'get', 'pod', "$($Opt['pod'])", '-o', 'jsonpath={.status.startTime}')
    Invoke-TkShow @('Service account', 'kn', 'get', 'pod', "$($Opt['pod'])", '-o', 'jsonpath={.spec.serviceAccountName}')
    Invoke-TkShow @('Quality of service', 'kn', 'get', 'pod', "$($Opt['pod'])", '-o', 'jsonpath={.status.qosClass}')
    Invoke-TkShow @('Owner', 'tpl', '{{range .metadata.ownerReferences}}{{.kind}}/{{.name}} {{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkEvidence @('Containers (name: image, ready, restarts, state)', 'tpl', '{{range .status.initContainerStatuses}}{{.name}} (init): {{.image}}, ready={{.ready}}, restarts={{.restartCount}}{{with .state.waiting}}, waiting: {{.reason}}{{end}}{{with .state.terminated}}, terminated: {{.reason}} ({{.exitCode}}){{end}}{{with .state.running}}, running{{end}}{{"\n"}}{{end}}{{range .status.containerStatuses}}{{.name}}: {{.image}}, ready={{.ready}}, restarts={{.restartCount}}{{with .state.waiting}}, waiting: {{.reason}}{{end}}{{with .state.terminated}}, terminated: {{.reason}} ({{.exitCode}}){{end}}{{with .state.running}}, running since {{.startedAt}}{{end}}{{"\n"}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkEvidence @('Resources (container: cpu request/limit, memory request/limit)', 'tpl', '{{range .spec.containers}}{{.name}}: cpu {{with .resources.requests}}{{with .cpu}}{{.}}{{end}}{{end}}/{{with .resources.limits}}{{with .cpu}}{{.}}{{end}}{{end}}, memory {{with .resources.requests}}{{with .memory}}{{.}}{{end}}{{end}}/{{with .resources.limits}}{{with .memory}}{{.}}{{end}}{{end}}{{"\n"}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkEvidence @('Volumes (name: source)', 'tpl', '{{range .spec.volumes}}{{.name}}: {{if .configMap}}ConfigMap {{.configMap.name}}{{else if .secret}}Secret {{.secret.secretName}}{{else if .persistentVolumeClaim}}claim {{.persistentVolumeClaim.claimName}}{{else if .emptyDir}}emptyDir{{else if .projected}}projected{{else}}other{{end}}{{"\n"}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkEvidence @('Conditions', 'tpl', $Tpl_conditions, 'pod', "$($Opt['pod'])")
    Invoke-TkEvidence @('Last terminations', 'tpl', '{{range .status.containerStatuses}}{{$c := .name}}{{with .lastState.terminated}}{{$c}}: {{.reason}}, exit code {{.exitCode}}, at {{.finishedAt}}{{"\n"}}{{end}}{{end}}', 'pod', "$($Opt['pod'])")
    Invoke-TkWcheck @('No warning events for the pod', 'empty', '', '20', 'What Kubernetes reported about this pod.', 'get-pod-events diagnose-pod', 'last', '10', 'tpl', $Tpl_warn_events, 'events', "--field-selector=involvedObject.name=$($Opt['pod']),type=Warning")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
