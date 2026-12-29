# =============================================================================
# delete-pod.ps1 - Delete one pod after confirmation; its controller normally starts a replacement.
#
# Category  : 07-pods (Pod Management)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-pod.ps1 --help   (or delete-pod.bat /?)
#
# Generated from registry/07-pods.yaml by tools/generate.py.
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
  delete-pod  (version 1.0.0, category 07-pods)

PURPOSE
  Delete one pod after confirmation; its controller normally starts a
  replacement.

SIMPLE EXPLANATION
  A pod is like one employee at a workstation. Deleting the pod sends that
  employee home. If a staffing plan (a Deployment or other controller) owns
  the pod, a replacement arrives automatically; if nothing owns it, the
  workstation stays empty.

WHEN TO USE
  - The pod is no longer needed.

USAGE
  Linux/macOS   ./delete-pod.sh --pod VALUE [OPTIONS]
  Windows       delete-pod.bat --pod VALUE [OPTIONS]
  PowerShell    .\delete-pod.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

OPTIONAL ARGUMENTS
  --grace-period VALUE  Seconds to wait for a clean shutdown (default: the
                        pod's own setting)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./delete-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    ./delete-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --dry-run
  Windows
    delete-pod.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    delete-pod.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get pod <pod> -o go-template=<fields>
  kubectl delete pod <pod> [--grace-period=<grace-period>] --wait=false (adds --dry-run=server with
  --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Deleting a controller-managed pod restarts one copy; it does not remove
  the application. Use delete-deployment to remove the application.
  With a single replica, users may see errors until the replacement is
  Ready.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pod
  delete pod

COMMON ERRORS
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
  restart-deployment, get-pods, wait-for-pod, delete-deployment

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
  https://kubernetes.io/docs/concepts/workloads/pods/
  https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
============================================================
'@
Initialize-Tk @{ Name = 'delete-pod'; Purpose = 'Delete one pod after confirmation; its controller normally starts a replacement.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name'
Add-TkArg 'grace-period' 'value' '' 'int' 0 'Seconds to wait for a clean shutdown (default: the pod''s own setting)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['owner'] = Get-TkValue @('tpl', '{{range .metadata.ownerReferences}}{{.kind}}/{{.name}} {{end}}', 'pod', "$($Opt['pod'])")
    if ($Opt['owner']) {
        Invoke-TkNote @("This pod is managed by $($Opt['owner']). Kubernetes will create a replacement pod after the delete.")
    } else {
        Invoke-TkNote @('This pod has no controller. It will NOT be recreated after the delete.')
    }
    $a = @("Delete pod/$($Opt['pod'])", 'delete', 'pod', "$($Opt['pod'])")
    if ($Opt['grace-period']) { $a += "--grace-period=$($Opt['grace-period'])" }
    $a += '--wait=false'
    Invoke-TkDestroy $a
}

Start-Tk { Invoke-Main }
