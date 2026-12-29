# =============================================================================
# delete-namespace.ps1 - Delete a namespace and everything in it, after an explicit confirmation.
#
# Category  : 04-namespaces (Namespace Management)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-namespace.ps1 --help   (or delete-namespace.bat /?)
#
# Generated from registry/04-namespaces.yaml by tools/generate.py.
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
  delete-namespace  (version 1.0.0, category 04-namespaces)

PURPOSE
  Delete a namespace and everything in it, after an explicit confirmation.

SIMPLE EXPLANATION
  A namespace is like one department of the store. Deleting it closes the
  whole department: every employee, shelf, phone number and record in it is
  removed. This cannot be undone, so the script counts what is inside,
  refuses protected system namespaces and makes you type the name before it
  continues.

WHEN TO USE
  - The namespace is no longer needed.

USAGE
  Linux/macOS   ./delete-namespace.sh --namespace VALUE [OPTIONS]
  Windows       delete-namespace.bat --namespace VALUE [OPTIONS]
  PowerShell    .\delete-namespace.ps1 --namespace VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --namespace VALUE     Name of the namespace to delete [default: profile
                        DEFAULT_NAMESPACE]

OPTIONAL ARGUMENTS
  --no-wait             Return right away instead of waiting for the
                        deletion to finish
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
    ./delete-namespace.sh --namespace demo --dry-run
    ./delete-namespace.sh --namespace demo --yes
  Windows
    delete-namespace.bat --namespace demo --dry-run
    delete-namespace.bat --namespace demo --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace <namespace> -o name
  kubectl get pods --namespace=<namespace> -o go-template=<fields>
  kubectl get persistentvolumeclaims --namespace=<namespace> -o go-template=<fields>
  kubectl get secrets --namespace=<namespace> --field-selector=type=helm.sh/release.v1 -o
  go-template=<fields>
  kubectl delete namespace <namespace> [--wait=false] (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: not required.
  Protected namespaces (PROTECTED_NAMESPACES, for example kube-system and
  istio-system) are always refused.
  Uninstall Helm releases first (uninstall-helm-release) so their
  cluster-wide resources are cleaned up too.
  Make a backup first: backup-namespace.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
  delete namespace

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
  backup-namespace, uninstall-helm-release, list-namespaces,
  get-namespace-resources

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
  https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/
  https://kubernetes.io/docs/concepts/policy/resource-quotas/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
============================================================
'@
Initialize-Tk @{ Name = 'delete-namespace'; Purpose = 'Delete a namespace and everything in it, after an explicit confirmation.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 1 'Name of the namespace to delete'
Add-TkArg 'no-wait' 'flag' '' '' 0 'Return right away instead of waiting for the deletion to finish'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_one_per_item = (@'
{{range .items}}x{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkExplicit @('namespace')
    Invoke-TkGuardNamespace @("$($Opt['namespace'])")
    if (-not (Test-TkOk @('k', 'get', 'namespace', "$($Opt['namespace'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Namespace '$($Opt['namespace'])' does not exist.")
    }
    $Opt['pods'] = Get-TkValueTry @('count', 'ctpl', $Tpl_one_per_item, 'pods', "--namespace=$($Opt['namespace'])")
    $Opt['pvcs'] = Get-TkValueTry @('count', 'ctpl', $Tpl_one_per_item, 'persistentvolumeclaims', "--namespace=$($Opt['namespace'])")
    $Opt['releases'] = Get-TkValueTry @('count', 'ctpl', $Tpl_one_per_item, 'secrets', "--namespace=$($Opt['namespace'])", '--field-selector=type=helm.sh/release.v1')
    Invoke-TkNote @("Namespace '$($Opt['namespace'])' currently holds: $($Opt['pods']) pod(s), $($Opt['pvcs']) PersistentVolumeClaim(s), $($Opt['releases']) Helm release record(s).")
    Invoke-TkNote @('Deleting it removes ALL of them. Data on volumes with reclaim policy ''Delete'' is lost for good.')
    Invoke-TkConfirmName @("$($Opt['namespace'])", "This deletes namespace '$($Opt['namespace'])' and everything inside it.")
    $a = @("Delete namespace $($Opt['namespace'])", 'delete', 'namespace', "$($Opt['namespace'])")
    if ($Opt['no-wait']) { $a += '--wait=false' }
    Invoke-TkCdestroy $a
}

Start-Tk { Invoke-Main }
