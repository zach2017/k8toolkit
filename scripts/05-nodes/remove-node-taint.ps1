# =============================================================================
# remove-node-taint.ps1 - Remove a taint from a node.
#
# Category  : 05-nodes (Node Management)
# Operation : CHANGE (modifies resources)
# Help      : .\remove-node-taint.ps1 --help   (or remove-node-taint.bat /?)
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
  remove-node-taint  (version 1.0.0, category 05-nodes)

PURPOSE
  Remove a taint from a node.

SIMPLE EXPLANATION
  A node is like one work area of the store with its own counters and power
  outlets; employees (pods) are placed on it. This script takes a tag or
  setting off the nodes.

WHEN TO USE
  - A label or mark is no longer wanted.

USAGE
  Linux/macOS   ./remove-node-taint.sh --node VALUE --key VALUE [OPTIONS]
  Windows       remove-node-taint.bat --node VALUE --key VALUE [OPTIONS]
  PowerShell    .\remove-node-taint.ps1 --node VALUE --key VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --node VALUE          Node name
  --key VALUE           Taint key

OPTIONAL ARGUMENTS
  --effect VALUE        Only the taint with this effect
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
    ./remove-node-taint.sh --node worker-1 --key environment
    ./remove-node-taint.sh --node worker-1 --key environment --dry-run
  Windows
    remove-node-taint.bat --node worker-1 --key environment
    remove-node-taint.bat --node worker-1 --key environment --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl taint node <node> <key>:<effect>- (adds --dry-run=server with --dry-run)
  kubectl taint node <node> <key>- (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: sometimes required (depends on your cluster
  RBAC).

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
  taint-node, get-node-taints, uncordon-node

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
Initialize-Tk @{ Name = 'remove-node-taint'; Purpose = 'Remove a taint from a node.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'node' 'value' '' 'k8sname' 1 'Node name'
Add-TkArg 'key' 'value' '' 'str' 1 'Taint key'
Add-TkArg 'effect' 'value' '' 'enum:NoSchedule,PreferNoSchedule,NoExecute' 0 'Only the taint with this effect'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['effect']) {
        Invoke-TkCmutate @("Remove taint $($Opt['key']):$($Opt['effect']) from node $($Opt['node'])", 'taint', 'node', "$($Opt['node'])", "$($Opt['key']):$($Opt['effect'])-")
    } else {
        Invoke-TkCmutate @("Remove taint $($Opt['key']) from node $($Opt['node'])", 'taint', 'node', "$($Opt['node'])", "$($Opt['key'])-")
    }
}

Start-Tk { Invoke-Main }
