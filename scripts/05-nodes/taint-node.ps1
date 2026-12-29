# =============================================================================
# taint-node.ps1 - Add a taint to a node so that only pods that tolerate it are scheduled there.
#
# Category  : 05-nodes (Node Management)
# Operation : CHANGE (modifies resources)
# Help      : .\taint-node.ps1 --help   (or taint-node.bat /?)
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
  taint-node  (version 1.0.0, category 05-nodes)

PURPOSE
  Add a taint to a node so that only pods that tolerate it are scheduled
  there.

SIMPLE EXPLANATION
  A node is like one work area of the store with its own counters and power
  outlets; employees (pods) are placed on it. This script marks a node so
  that ordinary pods stay away from it.

WHEN TO USE
  - A node is reserved for special work or is being prepared for
    maintenance.

USAGE
  Linux/macOS   ./taint-node.sh --node VALUE --key VALUE [OPTIONS]
  Windows       taint-node.bat --node VALUE --key VALUE [OPTIONS]
  PowerShell    .\taint-node.ps1 --node VALUE --key VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --node VALUE          Node name
  --key VALUE           Taint key

OPTIONAL ARGUMENTS
  --value VALUE         Taint value
  --effect VALUE        What happens to pods that do not tolerate the taint
                        [default: NoSchedule]
  --dry-run             Preview the change without applying it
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
    ./taint-node.sh --node worker-1 --key environment
    ./taint-node.sh --node worker-1 --key environment --dry-run
  Windows
    taint-node.bat --node worker-1 --key environment
    taint-node.bat --node worker-1 --key environment --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl taint node <node> <key>=<value>:<effect> --overwrite (adds --dry-run=server with
  --dry-run)
  kubectl taint node <node> <key>:<effect> --overwrite (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: sometimes required (depends on your cluster
  RBAC).
  NoSchedule keeps new pods away; NoExecute also removes running ones.
  On AKS, set taints on the node pool so that they survive node replacement.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  patch nodes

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-node-taints, remove-node-taint, cordon-node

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
Initialize-Tk @{ Name = 'taint-node'; Purpose = 'Add a taint to a node so that only pods that tolerate it are scheduled there.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'node' 'value' '' 'k8sname' 1 'Node name'
Add-TkArg 'key' 'value' '' 'str' 1 'Taint key'
Add-TkArg 'value' 'value' '' 'str' 0 'Taint value'
Add-TkArg 'effect' 'value' 'NoSchedule' 'enum:NoSchedule,PreferNoSchedule,NoExecute' 0 'What happens to pods that do not tolerate the taint'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['effect'])" -ceq 'NoExecute') {
        Invoke-TkNote @('NoExecute also EVICTS running pods that do not tolerate the taint.')
    }
    if ($Opt['value']) {
        Invoke-TkCmutate @("Taint node $($Opt['node']) with $($Opt['key'])=$($Opt['value']):$($Opt['effect'])", 'taint', 'node', "$($Opt['node'])", "$($Opt['key'])=$($Opt['value']):$($Opt['effect'])", '--overwrite')
    } else {
        Invoke-TkCmutate @("Taint node $($Opt['node']) with $($Opt['key']):$($Opt['effect'])", 'taint', 'node', "$($Opt['node'])", "$($Opt['key']):$($Opt['effect'])", '--overwrite')
    }
}

Start-Tk { Invoke-Main }
