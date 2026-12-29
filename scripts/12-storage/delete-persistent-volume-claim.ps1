# =============================================================================
# delete-persistent-volume-claim.ps1 - Delete a PersistentVolumeClaim after an explicit confirmation; this can destroy the stored data.
#
# Category  : 12-storage (Storage)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-persistent-volume-claim.ps1 --help   (or delete-persistent-volume-claim.bat /?)
#
# Generated from registry/12-storage.yaml by tools/generate.py.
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
  delete-persistent-volume-claim  (version 1.0.0, category 12-storage)

PURPOSE
  Delete a PersistentVolumeClaim after an explicit confirmation; this can
  destroy the stored data.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script removes volumes
  after asking for confirmation.

WHEN TO USE
  - The volume is no longer needed.

USAGE
  Linux/macOS   ./delete-persistent-volume-claim.sh --name VALUE [OPTIONS]
  Windows       delete-persistent-volume-claim.bat --name VALUE [OPTIONS]
  PowerShell    .\delete-persistent-volume-claim.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Claim name

OPTIONAL ARGUMENTS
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
    ./delete-persistent-volume-claim.sh --namespace demo --name demo-data --dry-run
    ./delete-persistent-volume-claim.sh --namespace demo --name demo-data
  Windows
    delete-persistent-volume-claim.bat --namespace demo --name demo-data --dry-run
    delete-persistent-volume-claim.bat --namespace demo --name demo-data

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get persistentvolumeclaim <name> -o go-template=<fields>
  kubectl get persistentvolume <pv> -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl delete persistentvolumeclaim <name> --wait=false (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: not required.
  Without --yes you must type the claim name to confirm.
  Deleting the claim of a database deletes the database unless the reclaim
  policy is Retain or you have a backup.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list persistentvolumeclaim
  get, list persistentvolume
  delete persistentvolumeclaim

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
  get-persistent-volume-claims, create-volume-snapshot, backup-postgresql,
  get-storage-classes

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
  https://kubernetes.io/docs/concepts/storage/persistent-volumes/
  https://kubernetes.io/docs/concepts/storage/storage-classes/
  https://kubernetes.io/docs/concepts/storage/volume-snapshots/
============================================================
'@
Initialize-Tk @{ Name = 'delete-persistent-volume-claim'; Purpose = 'Delete a PersistentVolumeClaim after an explicit confirmation; this can destroy the stored data.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Claim name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkExplicit @('name')
    $Opt['phase'] = Get-TkValue @('tpl', '{{.status.phase}}', 'persistentvolumeclaim', "$($Opt['name'])")
    $Opt['pv'] = Get-TkValueTry @('tpl', '{{or .spec.volumeName ""}}', 'persistentvolumeclaim', "$($Opt['name'])")
    if ($Opt['pv']) {
        $Opt['reclaim'] = Get-TkValueTry @('ctpl', '{{.spec.persistentVolumeReclaimPolicy}}', 'persistentvolume', "$($Opt['pv'])")
        if ("$($Opt['reclaim'])" -ceq 'Delete') {
            Invoke-TkWarn @('The volume''s reclaim policy is Delete: the disk AND ITS DATA will be destroyed. There is no undo. Back up first (backup-postgresql, create-volume-snapshot).')
        } else {
            Invoke-TkNote @("The volume's reclaim policy is '$($Opt['reclaim'])': the disk is kept after the claim is deleted, but a new claim will not reuse it automatically.")
        }
    }
    $Opt['users'] = Get-TkValueTry @('grep', '.', 'tpl', "{{range .items}}{{`$n := .metadata.name}}{{range .spec.volumes}}{{with .persistentVolumeClaim}}{{if eq .claimName `"$($Opt['name'])`"}}{{`$n}} {{end}}{{end}}{{end}}{{end}}", 'pods')
    if ($Opt['users']) {
        Invoke-TkWarn @("Pods still use this claim: $($Opt['users']). Kubernetes will keep the claim in 'Terminating' until those pods are gone.")
    }
    Invoke-TkConfirmName @("$($Opt['name'])", "Delete persistentvolumeclaim/$($Opt['name']) (status $($Opt['phase'])) in namespace $(Get-TkVal 'NS').")
    $Opt['yes'] = 'true'
    Invoke-TkDestroy @("Delete persistentvolumeclaim/$($Opt['name'])", 'delete', 'persistentvolumeclaim', "$($Opt['name'])", '--wait=false')
}

Start-Tk { Invoke-Main }
