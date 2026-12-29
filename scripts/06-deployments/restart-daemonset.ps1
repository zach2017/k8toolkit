# =============================================================================
# restart-daemonset.ps1 - Restart every pod of a DaemonSet one after another (rolling restart).
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : CHANGE (modifies resources)
# Help      : .\restart-daemonset.ps1 --help   (or restart-daemonset.bat /?)
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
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
  restart-daemonset  (version 1.0.0, category 06-deployments)

PURPOSE
  Restart every pod of a DaemonSet one after another (rolling restart).

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script replaces the running copies one at a time with fresh ones.

WHEN TO USE
  - Configuration changed and the pods must pick it up.
  - The application is stuck but the pods look healthy.

USAGE
  Linux/macOS   ./restart-daemonset.sh --name VALUE [OPTIONS]
  Windows       restart-daemonset.bat --name VALUE [OPTIONS]
  PowerShell    .\restart-daemonset.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          DaemonSet name

OPTIONAL ARGUMENTS
  --wait                Wait until the restart is complete
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./restart-daemonset.sh --namespace demo --name my-daemonset --dry-run
    ./restart-daemonset.sh --namespace demo --name my-daemonset --wait
  Windows
    restart-daemonset.bat --namespace demo --name my-daemonset --dry-run
    restart-daemonset.bat --namespace demo --name my-daemonset --wait

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get daemonset <name> -o name
  kubectl rollout restart daemonset/<name>
  kubectl rollout status daemonset/<name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  A DaemonSet restarts its pods node by node (one node at a time unless its
  update strategy says otherwise).
  kubectl has no server-side dry run for a restart, so --dry-run prints a
  preview only.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list daemonset
  patch daemonset
  get, watch daemonset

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
  restart-deployment, get-daemonsets, get-pods, restart-injected-deployment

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
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
'@
Initialize-Tk @{ Name = 'restart-daemonset'; Purpose = 'Restart every pod of a DaemonSet one after another (rolling restart).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'DaemonSet name'
Add-TkArg 'wait' 'flag' '' '' 0 'Wait until the restart is complete'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('kn', 'get', 'daemonset', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "DaemonSet '$($Opt['name'])' was not found in namespace $(Get-TkVal 'NS').")
    }
    Invoke-TkMutatePreview @("Rolling restart of daemonset/$($Opt['name'])", 'rollout', 'restart', "daemonset/$($Opt['name'])")
    if (($Opt['wait']) -and (-not $Opt['dry-run'])) {
        Invoke-TkRolloutWait @("daemonset/$($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
