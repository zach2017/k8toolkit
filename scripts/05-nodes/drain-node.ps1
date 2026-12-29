# =============================================================================
# drain-node.ps1 - Safely move pods off a node for maintenance, respecting PodDisruptionBudgets.
#
# Category  : 05-nodes (Node Management)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\drain-node.ps1 --help   (or drain-node.bat /?)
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
  drain-node  (version 1.0.0, category 05-nodes)

PURPOSE
  Safely move pods off a node for maintenance, respecting
  PodDisruptionBudgets.

SIMPLE EXPLANATION
  A node is like one work area of the store. Draining it politely asks
  everyone working there to move to another area so the floor can be
  repaired. A staffing rule (a PodDisruptionBudget) can say 'never fewer
  than two cashiers at once'; the drain obeys such rules and waits instead
  of breaking them. Notes left on a desk (emptyDir data) do not move with
  the person.

WHEN TO USE
  - A node must be emptied for maintenance or replacement.

USAGE
  Linux/macOS   ./drain-node.sh --node VALUE [OPTIONS]
  Windows       drain-node.bat --node VALUE [OPTIONS]
  PowerShell    .\drain-node.ps1 --node VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --node VALUE          Node name

OPTIONAL ARGUMENTS
  --delete-emptydir-data
                        Also evict pods that use emptyDir volumes (their
                        local data is DELETED)
  --force               Also evict pods that no controller manages (they are
                        NOT recreated)
  --grace-period VALUE  Seconds each pod gets to stop (default: the pod's
                        own setting)
  --no-ignore-daemonsets
                        Fail instead of skipping DaemonSet pods
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./drain-node.sh --node worker-1 --dry-run
    ./drain-node.sh --node worker-1 --timeout 10m --yes
  Windows
    drain-node.bat --node worker-1 --dry-run
    drain-node.bat --node worker-1 --timeout 10m --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get node <node> -o name
  kubectl get pods --all-namespaces --field-selector=spec.nodeName=<node> -o go-template=<fields>
  kubectl get poddisruptionbudgets --all-namespaces -o go-template=<fields>
  kubectl drain <node> [--ignore-daemonsets] [--delete-emptydir-data] [--force]
  [--grace-period=<grace-period>] --timeout=<timeout>s (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: required (cluster-admin or equivalent).
  PodDisruptionBudgets are never bypassed: this script does not use
  --disable-eviction.
  Local data (emptyDir) and pods without a controller are only touched when
  you pass the matching flag.
  Stateful workloads move only if their volumes can attach to another node
  (zone and access mode matter).
  On AKS, upgrading or scaling a node pool drains nodes for you; draining by
  hand is for one-off maintenance. A drained node still costs money until
  the pool is scaled down.
  Single-replica workloads are unavailable while their pod restarts
  elsewhere.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list node
  get, list pods
  get, list poddisruptionbudgets
  patch nodes; list pods; create pods/eviction

COMMON ERRORS
  - Timeout (exit 7): an eviction was blocked, usually by a
    PodDisruptionBudget with no disruptions allowed.
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  cordon-node, uncordon-node, get-node-pods, get-pod-disruption-budgets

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
Initialize-Tk @{ Name = 'drain-node'; Purpose = 'Safely move pods off a node for maintenance, respecting PodDisruptionBudgets.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'node' 'value' '' 'k8sname' 1 'Node name'
Add-TkArg 'delete-emptydir-data' 'flag' '' '' 0 'Also evict pods that use emptyDir volumes (their local data is DELETED)'
Add-TkArg 'force' 'flag' '' '' 0 'Also evict pods that no controller manages (they are NOT recreated)'
Add-TkArg 'grace-period' 'value' '' 'int' 0 'Seconds each pod gets to stop (default: the pod''s own setting)'
Add-TkArg 'no-ignore-daemonsets' 'flag' '' '' 0 'Fail instead of skipping DaemonSet pods'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_node_pods_brief = (@'
{{range .items}}{{.metadata.namespace}}/{{.metadata.name}} {{range .metadata.ownerReferences}}({{.kind}}){{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_local_storage_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{$ns := .metadata.namespace}}{{range .spec.volumes}}{{$e := printf "%v" .emptyDir}}{{if and (ne $e "<nil>") (ne $e "<no value>")}}{{$ns}}/{{$n}} uses emptyDir volume {{.name}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_unmanaged_pods = (@'
{{range .items}}{{if not .metadata.ownerReferences}}{{.metadata.namespace}}/{{.metadata.name}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_pdbs = (@'
{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: allowed disruptions {{.status.disruptionsAllowed}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not (Test-TkOk @('k', 'get', 'node', "$($Opt['node'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Node '$($Opt['node'])' does not exist.")
    }
    Invoke-TkNote @('What draining does:')
    Invoke-TkNote @('  1. Cordons the node (no new pods).')
    Invoke-TkNote @('  2. Evicts each pod through the Eviction API. PodDisruptionBudgets are respected: a pod is')
    Invoke-TkNote @('     only evicted when its budget allows it, otherwise the drain waits (until --timeout).')
    Invoke-TkNote @('  3. DaemonSet pods stay (the DaemonSet would recreate them at once).')
    Invoke-TkNote @('')
    Invoke-TkNote @('Pods on this node:')
    Invoke-TkEvidence @('Pods on the node', 'ctpl', $Tpl_node_pods_brief, 'pods', '--all-namespaces', "--field-selector=spec.nodeName=$($Opt['node'])")
    $Opt['local'] = Get-TkValueTry @('ctpl', $Tpl_local_storage_pods, 'pods', '--all-namespaces', "--field-selector=spec.nodeName=$($Opt['node'])")
    if (($Opt['local']) -and (-not $Opt['delete-emptydir-data'])) {
        Invoke-TkNote @('These pods use emptyDir (local) storage. The drain will stop at them unless you add --delete-emptydir-data,')
        Invoke-TkNote @('which DELETES that local data:')
        Invoke-TkSay @("$($Opt['local'])")
    }
    $Opt['bare'] = Get-TkValueTry @('ctpl', $Tpl_unmanaged_pods, 'pods', '--all-namespaces', "--field-selector=spec.nodeName=$($Opt['node'])")
    if (($Opt['bare']) -and (-not $Opt['force'])) {
        Invoke-TkNote @('These pods have no controller. The drain will stop at them unless you add --force; they are then')
        Invoke-TkNote @('deleted and NOT recreated:')
        Invoke-TkSay @("$($Opt['bare'])")
    }
    Invoke-TkNote @('PodDisruptionBudgets in the cluster:')
    Invoke-TkEvidence @('PodDisruptionBudgets', 'ctpl', $Tpl_pdbs, 'poddisruptionbudgets', '--all-namespaces')
    $a = @("Drain node $($Opt['node'])", 'drain', "$($Opt['node'])")
    if (-not $Opt['no-ignore-daemonsets']) { $a += '--ignore-daemonsets' }
    if ($Opt['delete-emptydir-data']) { $a += '--delete-emptydir-data' }
    if ($Opt['force']) { $a += '--force' }
    if ($Opt['grace-period']) { $a += "--grace-period=$($Opt['grace-period'])" }
    $a += "--timeout=$($Opt['timeout'])s"
    Invoke-TkCdestroy $a
    Invoke-TkNote @("The node stays cordoned. Run uncordon-node --node $($Opt['node']) when maintenance is finished.")
}

Start-Tk { Invoke-Main }
