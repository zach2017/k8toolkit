#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# backup-persistent-data.sh - Take volume snapshots of PersistentVolumeClaims - only when the cluster's storage supports snapshots; otherwise explain what to do instead.
#
# Category  : 39-backup (Backup)
# Operation : CHANGE (modifies resources)
# Help      : ./backup-persistent-data.sh --help
#
# Generated from registry/39-backup.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='backup-persistent-data'
TK_PURPOSE='Take volume snapshots of PersistentVolumeClaims - only when the cluster'\''s storage supports snapshots; otherwise explain what to do instead.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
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
TK_HELP_EOF

tk_begin
tk_arg pvc value '' 'k8sname' 0 'Claim to snapshot (default: every claim in the namespace)'
tk_arg snapshot-class value '' 'k8sname' 0 'VolumeSnapshotClass to use (default: found automatically when there is exactly one for the driver)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_snapshot <<'TK_BLOCK_EOF' || true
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
TK_BLOCK_EOF
TPL_snapshot="${TPL_snapshot%$'\n'}"

main() {
  local _i _k _v
  OPT_CLAIMS="$(tk_get_try tpl '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}' persistentvolumeclaims)"
  if [ -z "${OPT_CLAIMS}" ]; then
    tk_fail 6 "No PersistentVolumeClaim in namespace $(tk_value 'NS'): there is no volume data to back up."
  fi
  if [ -n "${OPT_PVC}" ]; then
    if ! tk_ok kn get persistentvolumeclaim "${OPT_PVC}" -o name; then
      tk_fail 6 "PersistentVolumeClaim ${OPT_PVC} was not found in namespace $(tk_value 'NS')."
    fi
    OPT_CLAIMS="${OPT_PVC}"
  fi
  tk_note 'Volume data and manifests are different things: this script deals with the DATA inside volumes.'
  if ! tk_ok k get customresourcedefinition volumesnapshots.snapshot.storage.k8s.io -o name; then
    tk_note 'This cluster has no volume snapshot support (the VolumeSnapshot CRDs are not installed).'
    tk_note 'Kind and Docker Desktop use simple local storage that cannot take snapshots.'
    tk_note 'What to do instead:'
    tk_note '  - Databases: take a logical dump (backup-keycloak-database, backup-postgresql). That is the reliable way anyway.'
    tk_note '  - Files: copy them out of the pod while the application is stopped (kubectl cp), or use a backup tool such as Velero.'
    tk_fail 16 'Volume snapshots are not supported by this cluster. Nothing was done.'
  fi
  OPT_CLASSES="$(tk_get_try ctpl '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}' volumesnapshotclasses.snapshot.storage.k8s.io)"
  if [ -z "${OPT_CLASSES}" ]; then
    tk_fail 16 'The snapshot CRDs exist, but there is no VolumeSnapshotClass: the storage driver of this cluster is not set up for snapshots. Nothing was done.'
  fi
  if [ -z "${OPT_SNAPSHOT_CLASS}" ]; then
    OPT_N="$(tk_get count ctpl '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}' volumesnapshotclasses.snapshot.storage.k8s.io)" || exit $?
    if [ "${OPT_N}" != 1 ]; then
      tk_fail 2 "There are ${OPT_N} VolumeSnapshotClasses. Choose one with --snapshot-class: ${OPT_CLASSES}"
    fi
    OPT_SNAPSHOT_CLASS="${OPT_CLASSES}"
  fi
  tk_warn 'A snapshot of a volume that is in use is only '\''crash-consistent'\'': like pulling the plug. For a database, prefer a dump, or stop the application first.'
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    OPT_PVC="${_i}"
    OPT_SNAPNAME="backup-${_i}-$(tk_value 'STAMPLOWER')"
    tk_apply "${TPL_snapshot}"
  done < <(tk_items "${OPT_CLAIMS}")
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Requested. Snapshots are ready when READYTOUSE is true: kubectl get volumesnapshots --namespace $(tk_value 'NS')"
    tk_note 'Cloud snapshots cost money until you delete them (delete the VolumeSnapshot object).'
  fi
}

tk_run main
