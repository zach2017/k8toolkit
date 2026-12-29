# =============================================================================
# diagnose-cluster.ps1 - Diagnose the cluster as a whole - API server, nodes, system pods, DNS, scheduling and recent warnings.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-cluster.ps1 --help   (or diagnose-cluster.bat /?)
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
  diagnose-cluster  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose the cluster as a whole - API server, nodes, system pods, DNS,
  scheduling and recent warnings.

SIMPLE EXPLANATION
  This is the caretaker's morning round: are the lights on (API server), are
  all buildings open (nodes), does the telephone exchange work (DNS), is
  anything blocked?

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-cluster.sh [OPTIONS]
  Windows       diagnose-cluster.bat [OPTIONS]
  PowerShell    .\diagnose-cluster.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./diagnose-cluster.sh
    ./diagnose-cluster.sh --output markdown --output-file ./reports/cluster-diagnosis.md
  Windows
    diagnose-cluster.bat
    diagnose-cluster.bat --output markdown --output-file .\reports/cluster-diagnosis.md

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz
  kubectl get nodes -o go-template=<fields>
  kubectl get pods --namespace=kube-system -o go-template=<fields>
  kubectl get deployments --namespace=kube-system --selector=k8s-app=kube-dns -o
  go-template=<fields>
  kubectl get apiservices -o go-template=<fields>
  kubectl get pods --all-namespaces -o go-template=<fields>
  kubectl get events --namespace=kube-system --field-selector=type=Warning --sort-by=.lastTimestamp
  -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /readyz
  get, list nodes
  get, list pods
  get, list deployments
  get, list apiservices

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
  get-cluster-health, diagnose-node, diagnose-dns, diagnose-namespace,
  get-cluster-errors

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
Initialize-Tk @{ Name = 'diagnose-cluster'; Purpose = 'Diagnose the cluster as a whole - API server, nodes, system pods, DNS, scheduling and recent warnings.'; Deps = 'kubectl' } $TkHelp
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

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkLreport @('Cluster diagnostic report')
    Invoke-TkField @('Context', "$(Get-TkVal 'CTX')")
    Invoke-TkField @('API server', "$(Get-TkVal 'SERVER')")
    Invoke-TkCheck @('The API server answers and reports ready', 'ok', '', '4', 'The API server did not answer /readyz. Nothing else can work without it.', 'check-cluster-access get-cluster-health', 'k', 'get', '--raw=/readyz')
    Invoke-TkCheck @('Every node is Ready', 'empty', '', '15', 'Nodes that are not Ready. Their pods are moved away after about five minutes.', 'diagnose-node get-node-conditions', 'ctpl', '{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}: {{.reason}}{{"\n"}}{{end}}{{end}}{{end}}', 'nodes')
    Invoke-TkWcheck @('No node is cordoned', 'empty', '', '20', 'Cordoned nodes accept no new pods.', 'get-node-status', 'ctpl', '{{range .items}}{{if .spec.unschedulable}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}', 'nodes')
    Invoke-TkCheck @('Every pod in kube-system is ready', 'empty', '', '15', 'System components that are not ready.', 'get-pods describe-pod get-pod-logs', 'ctpl', $Tpl_not_ready_pods, 'pods', '--namespace=kube-system')
    Invoke-TkCheck @('Cluster DNS has ready replicas', 'match', '^[1-9]', '15', 'CoreDNS has no ready replica: names cannot be resolved inside the cluster.', 'diagnose-dns', 'ctpl', '{{range .items}}{{or .status.readyReplicas 0}}{{"\n"}}{{end}}', 'deployments', '--namespace=kube-system', '--selector=k8s-app=kube-dns')
    Invoke-TkCheck @('Every registered API is available', 'empty', '', '15', 'Aggregated APIs that do not answer (metrics, external metrics ...). kubectl commands can hang or fail because of them.', 'check-metrics-api get-keda-status', 'ctpl', '{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Available") (ne .status "True")}}{{$n}}: {{.reason}}{{"\n"}}{{end}}{{end}}{{end}}', 'apiservices')
    Invoke-TkWcheck @('No pod is waiting for a node', 'empty', '', '20', 'Pods that the scheduler could not place.', 'diagnose-pending-pod get-node-capacity', 'ctpl', '{{range .items}}{{if eq .status.phase "Pending"}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .status.conditions}}{{if and (eq .type "PodScheduled") (eq .status "False")}}{{$n}}: {{printf "%.200s" .message}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'pods', '--all-namespaces')
    Invoke-TkWcheck @('No container is in a crash loop', 'empty', '', '20', 'Containers that keep crashing, in any namespace.', 'diagnose-crashloop get-crashloop-pods', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .status.containerStatuses}}{{with .state.waiting}}{{if eq .reason "CrashLoopBackOff"}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'pods', '--all-namespaces')
    Invoke-TkWcheck @('No recent warning events in kube-system', 'empty', '', '20', 'Warnings from system components.', 'get-cluster-errors get-namespace-events', 'last', '10', 'ctpl', $Tpl_warn_events, 'events', '--namespace=kube-system', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
