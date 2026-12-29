# =============================================================================
# generate-cluster-report.ps1 - Write a full cluster health report (version, nodes, workloads, storage, events and platform components).
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\generate-cluster-report.ps1 --help   (or generate-cluster-report.bat /?)
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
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
  generate-cluster-report  (version 1.0.0, category 02-cluster)

PURPOSE
  Write a full cluster health report (version, nodes, workloads, storage,
  events and platform components).

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-cluster-report.sh [OPTIONS]
  Windows       generate-cluster-report.bat [OPTIONS]
  PowerShell    .\generate-cluster-report.ps1 [OPTIONS]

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
    ./generate-cluster-report.sh --output html --output-file ./reports/cluster.html
    ./generate-cluster-report.sh --output json --fail-on-warning
  Windows
    generate-cluster-report.bat --output html --output-file .\reports/cluster.html
    generate-cluster-report.bat --output json --fail-on-warning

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
  kubectl top nodes
  kubectl get deployments --all-namespaces -o go-template=<fields>
  kubectl get pods --all-namespaces -o go-template=<fields>
  kubectl get persistentvolumes -o go-template=<fields>
  kubectl get events --all-namespaces --field-selector=type=Warning --sort-by=.lastTimestamp -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get on the non-resource URL /readyz
  get, list nodes
  get pods and nodes in metrics.k8s.io
  get, list deployments
  get, list pods
  get, list persistentvolumes
  get, list events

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
  get-cluster-status, get-cluster-health, generate-full-platform-report,
  generate-cluster-health-report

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/overview/components/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/
  https://kubernetes.io/docs/reference/using-api/health-checks/
============================================================
'@
Initialize-Tk @{ Name = 'generate-cluster-report'; Purpose = 'Write a full cluster health report (version, nodes, workloads, storage, events and platform components).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_one_per_item = (@'
{{range .items}}x{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_ready_nodes = (@'
{{range .items}}{{range .status.conditions}}{{if and (eq .type "Ready") (eq .status "True")}}x{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_notready_nodes = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_node_capacity = (@'
{{range .items}}{{.metadata.name}}: cpu {{.status.capacity.cpu}}, memory {{.status.capacity.memory}}, pods {{.status.capacity.pods}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_deploy_unavailable = (@'
{{range .items}}{{if ne (or .status.availableReplicas 0) (or .spec.replicas 0)}}{{.metadata.namespace}}/{{.metadata.name}} {{or .status.availableReplicas 0}}/{{or .spec.replicas 0}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_restarting = (@'
{{range $p := .items}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$p.metadata.namespace}}/{{$p.metadata.name}} ({{.name}}: {{.restartCount}} restarts){{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_pv_status = (@'
{{range .items}}{{.metadata.name}} {{.status.phase}} {{.spec.capacity.storage}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_pv_bad = (@'
{{range .items}}{{if and (ne .status.phase "Bound") (ne .status.phase "Available")}}{{.metadata.name}} {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.metadata.namespace}} {{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.120s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Cluster health report')
    Invoke-TkField @('Cluster name', "$(Get-TkVal 'CFG.CLUSTER_NAME')")
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkShow @('Cluster address', 'fn', 'tk_server_url')
    Invoke-TkStat @('Kubernetes version', 'kubernetesVersion', 'fn', 'tk_k8s_server_version')
    Invoke-TkCheck @('API server is available', 'ok', '', '15', 'The API server reports not ready.', 'check-api-server', 'k', 'get', '--raw=/readyz')
    Invoke-TkSection @('Nodes')
    Invoke-TkStat @('Node count', 'nodes', 'count', 'ctpl', $Tpl_one_per_item, 'nodes')
    Invoke-TkStat @('Ready nodes', 'readyNodes', 'count', 'ctpl', $Tpl_ready_nodes, 'nodes')
    Invoke-TkStat @('NotReady nodes', 'notReadyNodes', 'count', 'ctpl', $Tpl_notready_nodes, 'nodes')
    Invoke-TkCheck @('All nodes are Ready', 'empty', '', '15', 'At least one node is not Ready.', 'get-not-ready-nodes diagnose-node', 'ctpl', $Tpl_notready_nodes, 'nodes')
    Invoke-TkEvidence @('CPU, memory and pod capacity', 'ctpl', $Tpl_node_capacity, 'nodes')
    Invoke-TkEvidence @('CPU and memory utilization (needs Metrics Server)', 'k', 'top', 'nodes')
    Invoke-TkSection @('Workloads')
    Invoke-TkStat @('Namespace count', 'namespaces', 'count', 'ctpl', $Tpl_one_per_item, 'namespaces')
    Invoke-TkStat @('Deployment count', 'deployments', 'count', 'ctpl', $Tpl_one_per_item, 'deployments', '--all-namespaces')
    Invoke-TkStat @('Running pods', 'runningPods', 'count', 'ctpl', $Tpl_one_per_item, 'pods', '--all-namespaces', '--field-selector=status.phase=Running')
    Invoke-TkStat @('Pending pods', 'pendingPods', 'count', 'ctpl', $Tpl_one_per_item, 'pods', '--all-namespaces', '--field-selector=status.phase=Pending')
    Invoke-TkStat @('Failed pods', 'failedPods', 'count', 'ctpl', $Tpl_one_per_item, 'pods', '--all-namespaces', '--field-selector=status.phase=Failed')
    Invoke-TkWcheck @('No deployments are missing replicas', 'empty', '', '15', 'Some deployments have fewer available replicas than requested.', 'get-deployments diagnose-deployment', 'ctpl', $Tpl_deploy_unavailable, 'deployments', '--all-namespaces')
    Invoke-TkWcheck @('No containers restart frequently', 'empty', '', '15', 'Containers with more than 3 restarts.', 'get-pod-restarts get-crashloop-pods', 'ctpl', $Tpl_restarting, 'pods', '--all-namespaces')
    Invoke-TkSection @('Storage')
    Invoke-TkEvidence @('Persistent volume status', 'ctpl', $Tpl_pv_status, 'persistentvolumes')
    Invoke-TkWcheck @('No PersistentVolume is Released, Failed or Pending', 'empty', '', '15', 'These volumes are not usable right now.', 'get-persistent-volumes', 'ctpl', $Tpl_pv_bad, 'persistentvolumes')
    Invoke-TkSection @('Events')
    Invoke-TkStat @('Warning events', 'warningEvents', 'count', 'ctpl', $Tpl_one_per_item, 'events', '--all-namespaces', '--field-selector=type=Warning')
    Invoke-TkEvidence @('Recent warning events', 'ctpl', $Tpl_warn_events, 'events', '--all-namespaces', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkSection @('Platform components')
    Invoke-TkShow @('Istio', 'fn', 'tk_component_state', 'istio')
    Invoke-TkShow @('KEDA', 'fn', 'tk_component_state', 'keda')
    Invoke-TkShow @('Keycloak', 'fn', 'tk_component_state', 'keycloak')
    Invoke-TkShow @('PostgreSQL', 'fn', 'tk_component_state', 'postgresql')
    Invoke-TkShow @('Monitoring', 'fn', 'tk_component_state', 'monitoring')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
