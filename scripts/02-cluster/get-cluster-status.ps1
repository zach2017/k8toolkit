# =============================================================================
# get-cluster-status.ps1 - Show a one-screen summary of the cluster (version, nodes, workloads, pods and warnings).
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\get-cluster-status.ps1 --help   (or get-cluster-status.bat /?)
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
  get-cluster-status  (version 1.0.0, category 02-cluster)

PURPOSE
  Show a one-screen summary of the cluster (version, nodes, workloads, pods
  and warnings).

SIMPLE EXPLANATION
  A cluster is like the whole grocery store: many departments working
  together under one roof. This script reads the current cluster parts and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current cluster parts.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-status.sh [OPTIONS]
  Windows       get-cluster-status.bat [OPTIONS]
  PowerShell    .\get-cluster-status.ps1 [OPTIONS]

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
    ./get-cluster-status.sh --context kind-demo-cluster
    ./get-cluster-status.sh --output json
  Windows
    get-cluster-status.bat --context kind-demo-cluster
    get-cluster-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get nodes -o go-template=<fields>
  kubectl get pods --all-namespaces --field-selector=status.phase=Pending -o go-template=<fields>
  kubectl get pods --all-namespaces --field-selector=status.phase=Failed -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list nodes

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
  get-cluster-health, generate-cluster-report, get-nodes, get-unhealthy-pods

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
Initialize-Tk @{ Name = 'get-cluster-status'; Purpose = 'Show a one-screen summary of the cluster (version, nodes, workloads, pods and warnings).'; Deps = 'kubectl' } $TkHelp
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

function Invoke-Main {
    Invoke-TkReport @('Cluster status')
    Invoke-TkShow @('Cluster address', 'fn', 'tk_server_url')
    Invoke-TkStat @('Kubernetes version', 'kubernetesVersion', 'fn', 'tk_k8s_server_version')
    Invoke-TkStat @('Nodes', 'nodes', 'count', 'ctpl', $Tpl_one_per_item, 'nodes')
    Invoke-TkStat @('Ready nodes', 'readyNodes', 'count', 'ctpl', $Tpl_ready_nodes, 'nodes')
    Invoke-TkStat @('Namespaces', 'namespaces', 'count', 'ctpl', $Tpl_one_per_item, 'namespaces')
    Invoke-TkStat @('Deployments', 'deployments', 'count', 'ctpl', $Tpl_one_per_item, 'deployments', '--all-namespaces')
    Invoke-TkStat @('Running pods', 'runningPods', 'count', 'ctpl', $Tpl_one_per_item, 'pods', '--all-namespaces', '--field-selector=status.phase=Running')
    Invoke-TkStat @('Pending pods', 'pendingPods', 'count', 'ctpl', $Tpl_one_per_item, 'pods', '--all-namespaces', '--field-selector=status.phase=Pending')
    Invoke-TkStat @('Failed pods', 'failedPods', 'count', 'ctpl', $Tpl_one_per_item, 'pods', '--all-namespaces', '--field-selector=status.phase=Failed')
    Invoke-TkStat @('Warning events (last hour)', 'warningEvents', 'count', 'ctpl', $Tpl_one_per_item, 'events', '--all-namespaces', '--field-selector=type=Warning')
    Invoke-TkWcheck @('All nodes are Ready', 'empty', '', '15', 'At least one node is not Ready. Pods on it may be unreachable or get rescheduled.', 'get-not-ready-nodes diagnose-node', 'ctpl', $Tpl_notready_nodes, 'nodes')
    Invoke-TkWcheck @('No pods are Pending', 'eq', '0', '15', 'Pending pods are waiting for a node, a volume or an image.', 'get-pending-pods diagnose-pending-pod', 'count', 'ctpl', $Tpl_one_per_item, 'pods', '--all-namespaces', '--field-selector=status.phase=Pending')
    Invoke-TkWcheck @('No pods are Failed', 'eq', '0', '15', 'Failed pods stopped with an error.', 'get-failed-pods get-pod-errors', 'count', 'ctpl', $Tpl_one_per_item, 'pods', '--all-namespaces', '--field-selector=status.phase=Failed')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
