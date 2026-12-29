# =============================================================================
# check-node-storage.ps1 - Check the disk state of one node (DiskPressure condition and ephemeral storage).
#
# Category  : 05-nodes (Node Management)
# Operation : read-only
# Help      : .\check-node-storage.ps1 --help   (or check-node-storage.bat /?)
#
# Generated from registry/05-nodes.yaml by tools/generate.py.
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
  check-node-storage  (version 1.0.0, category 05-nodes)

PURPOSE
  Check the disk state of one node (DiskPressure condition and ephemeral
  storage).

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script inspects the
  volumes and tells you PASS or FAIL for each thing it looked at. It only
  looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-node-storage.sh --node VALUE [OPTIONS]
  Windows       check-node-storage.bat --node VALUE [OPTIONS]
  PowerShell    .\check-node-storage.ps1 --node VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --node VALUE          Node name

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
    ./check-node-storage.sh --node worker-1
    ./check-node-storage.sh --node worker-1 --output json
  Windows
    check-node-storage.bat --node worker-1
    check-node-storage.bat --node worker-1 --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get node <node> -o name
  kubectl get node <node> -o go-template=<fields>
  kubectl get pods --all-namespaces --field-selector=spec.nodeName=<node> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: sometimes required (depends on your cluster
  RBAC).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list node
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
  get-node-pressure, check-storage-capacity, drain-node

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
  https://kubernetes.io/docs/concepts/architecture/nodes/
  https://kubernetes.io/docs/tasks/administer-cluster/safely-drain-node/
  https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/
============================================================
'@
Initialize-Tk @{ Name = 'check-node-storage'; Purpose = 'Check the disk state of one node (DiskPressure condition and ephemeral storage).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'node' 'value' '' 'k8sname' 1 'Node name'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_local_storage_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{$ns := .metadata.namespace}}{{range .spec.volumes}}{{$e := printf "%v" .emptyDir}}{{if and (ne $e "<nil>") (ne $e "<no value>")}}{{$ns}}/{{$n}} uses emptyDir volume {{.name}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Node storage check')
    Invoke-TkField @('Node', "$($Opt['node'])")
    Invoke-TkCheck @('The node exists', 'ok', '', '6', 'No node with this name.', 'get-nodes', 'k', 'get', 'node', "$($Opt['node'])", '-o', 'name')
    Invoke-TkCheck @('DiskPressure is False', 'eq', 'False', '15', 'The node is running out of disk space; the kubelet will evict pods and refuse new images.', 'get-node-pods get-docker-disk-usage', 'ctpl', '{{range .status.conditions}}{{if eq .type "DiskPressure"}}{{.status}}{{end}}{{end}}', 'node', "$($Opt['node'])")
    Invoke-TkShow @('Ephemeral storage capacity', 'ctpl', '{{index .status.capacity "ephemeral-storage"}}', 'node', "$($Opt['node'])")
    Invoke-TkShow @('Ephemeral storage allocatable', 'ctpl', '{{index .status.allocatable "ephemeral-storage"}}', 'node', "$($Opt['node'])")
    Invoke-TkShow @('Volumes attached', 'count', 'ctpl', '{{range .status.volumesAttached}}{{.name}}{{"\n"}}{{end}}', 'node', "$($Opt['node'])")
    Invoke-TkEvidence @('Pods on this node that use emptyDir (local) volumes', 'ctpl', $Tpl_local_storage_pods, 'pods', '--all-namespaces', "--field-selector=spec.nodeName=$($Opt['node'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
