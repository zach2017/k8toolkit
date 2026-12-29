# =============================================================================
# backup-persistent-data.ps1 - Take volume snapshots of PersistentVolumeClaims - only when the cluster's storage supports snapshots; otherwise explain what to do instead.
#
# Category  : 39-backup (Backup)
# Operation : CHANGE (modifies resources)
# Help      : .\backup-persistent-data.ps1 --help   (or backup-persistent-data.bat /?)
#
# Generated from registry/39-backup.yaml by tools/generate.py.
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
  backup-persistent-data  (version 1.0.0, category 39-backup)

PURPOSE
  Take volume snapshots of PersistentVolumeClaims - only when the cluster's
  storage supports snapshots; otherwise explain what to do instead.

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script saves a copy of the backups to files on this
  computer. It reads from the cluster and does not change it.

WHEN TO USE
  - Before a risky change.
  - On a schedule.

USAGE
  Linux/macOS   ./backup-persistent-data.sh [OPTIONS]
  Windows       backup-persistent-data.bat [OPTIONS]
  PowerShell    .\backup-persistent-data.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pvc VALUE           Claim to snapshot (default: every claim in the
                        namespace)
  --snapshot-class VALUE
                        VolumeSnapshotClass to use (default: found
                        automatically when there is exactly one for the
                        driver)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./backup-persistent-data.sh --namespace database --dry-run
    ./backup-persistent-data.sh --namespace database --pvc data-postgresql-0 --snapshot-class csi-azuredisk-vsc
  Windows
    backup-persistent-data.bat --namespace database --dry-run
    backup-persistent-data.bat --namespace database --pvc data-postgresql-0 --snapshot-class csi-azuredisk-vsc

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get persistentvolumeclaims -o go-template=<fields>
  kubectl get persistentvolumeclaim <pvc> -o name
  kubectl get customresourcedefinition volumesnapshots.snapshot.storage.k8s.io -o name
  kubectl get volumesnapshotclasses.snapshot.storage.k8s.io -o go-template=<fields>
  kubectl apply -f <generated manifest: VolumeSnapshot>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Snapshot support is discovered first; nothing is attempted on storage that
  cannot do it.
  On Azure AKS the disk CSI driver supports snapshots; each snapshot is an
  Azure resource that is billed until it is deleted.
  A snapshot lives in the same storage system as the volume. It protects
  against mistakes, not against losing the storage account or the cluster's
  region.
  Restoring: create a new PersistentVolumeClaim with dataSource pointing at
  the VolumeSnapshot (see docs/31-Backup-and-Restore.md). The toolkit does
  not do this automatically, because it replaces live data.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list persistentvolumeclaims
  get, list persistentvolumeclaim
  get, list customresourcedefinition
  get, list volumesnapshotclasses
  get, create, patch volumesnapshot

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  backup-keycloak-database, backup-postgresql, get-persistent-volume-claims,
  get-storage-classes, backup-namespace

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
  docs/31-Backup-and-Restore.md
  https://kubernetes.io/docs/concepts/cluster-administration/manage-deployment/
  https://kubernetes.io/docs/concepts/storage/volume-snapshots/
  https://helm.sh/docs/helm/helm_get_values/
============================================================
'@
Initialize-Tk @{ Name = 'backup-persistent-data'; Purpose = 'Take volume snapshots of PersistentVolumeClaims - only when the cluster''s storage supports snapshots; otherwise explain what to do instead.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pvc' 'value' '' 'k8sname' 0 'Claim to snapshot (default: every claim in the namespace)'
Add-TkArg 'snapshot-class' 'value' '' 'k8sname' 0 'VolumeSnapshotClass to use (default: found automatically when there is exactly one for the driver)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_snapshot = (@'
apiVersion: snapshot.storage.k8s.io/v1
kind: VolumeSnapshot
metadata:
  name: %{snapname}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
    tk.toolkit/backup-of: %{pvc}
spec:
  volumeSnapshotClassName: %{snapshot-class}
  source:
    persistentVolumeClaimName: %{pvc}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['claims'] = Get-TkValueTry @('tpl', '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}', 'persistentvolumeclaims')
    if (-not $Opt['claims']) {
        Invoke-TkFail @('6', "No PersistentVolumeClaim in namespace $(Get-TkVal 'NS'): there is no volume data to back up.")
    }
    if ($Opt['pvc']) {
        if (-not (Test-TkOk @('kn', 'get', 'persistentvolumeclaim', "$($Opt['pvc'])", '-o', 'name'))) {
            Invoke-TkFail @('6', "PersistentVolumeClaim $($Opt['pvc']) was not found in namespace $(Get-TkVal 'NS').")
        }
        $Opt['claims'] = "$($Opt['pvc'])"
    }
    Invoke-TkNote @('Volume data and manifests are different things: this script deals with the DATA inside volumes.')
    if (-not (Test-TkOk @('k', 'get', 'customresourcedefinition', 'volumesnapshots.snapshot.storage.k8s.io', '-o', 'name'))) {
        Invoke-TkNote @('This cluster has no volume snapshot support (the VolumeSnapshot CRDs are not installed).')
        Invoke-TkNote @('Kind and Docker Desktop use simple local storage that cannot take snapshots.')
        Invoke-TkNote @('What to do instead:')
        Invoke-TkNote @('  - Databases: take a logical dump (backup-keycloak-database, backup-postgresql). That is the reliable way anyway.')
        Invoke-TkNote @('  - Files: copy them out of the pod while the application is stopped (kubectl cp), or use a backup tool such as Velero.')
        Invoke-TkFail @('16', 'Volume snapshots are not supported by this cluster. Nothing was done.')
    }
    $Opt['classes'] = Get-TkValueTry @('ctpl', '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}', 'volumesnapshotclasses.snapshot.storage.k8s.io')
    if (-not $Opt['classes']) {
        Invoke-TkFail @('16', 'The snapshot CRDs exist, but there is no VolumeSnapshotClass: the storage driver of this cluster is not set up for snapshots. Nothing was done.')
    }
    if (-not $Opt['snapshot-class']) {
        $Opt['n'] = Get-TkValue @('count', 'ctpl', '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}', 'volumesnapshotclasses.snapshot.storage.k8s.io')
        if ("$($Opt['n'])" -cne '1') {
            Invoke-TkFail @('2', "There are $($Opt['n']) VolumeSnapshotClasses. Choose one with --snapshot-class: $($Opt['classes'])")
        }
        $Opt['snapshot-class'] = "$($Opt['classes'])"
    }
    Invoke-TkWarn @('A snapshot of a volume that is in use is only ''crash-consistent'': like pulling the plug. For a database, prefer a dump, or stop the application first.')
    foreach ($i in (Get-TkItems $Opt['claims'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        $Opt['pvc'] = "$($i)"
        $Opt['snapname'] = "backup-$($i)-$(Get-TkVal 'STAMPLOWER')"
        Invoke-TkApply @($Tpl_snapshot)
    }
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Requested. Snapshots are ready when READYTOUSE is true: kubectl get volumesnapshots --namespace $(Get-TkVal 'NS')")
        Invoke-TkNote @('Cloud snapshots cost money until you delete them (delete the VolumeSnapshot object).')
    }
}

Start-Tk { Invoke-Main }
