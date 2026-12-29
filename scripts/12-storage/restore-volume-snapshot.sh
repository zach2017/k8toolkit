#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# restore-volume-snapshot.sh - Create a NEW PersistentVolumeClaim from a VolumeSnapshot (the original claim is not touched).
#
# Category  : 12-storage (Storage)
# Operation : CHANGE (modifies resources)
# Help      : ./restore-volume-snapshot.sh --help
#
# Generated from registry/12-storage.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='restore-volume-snapshot'
TK_PURPOSE='Create a NEW PersistentVolumeClaim from a VolumeSnapshot (the original claim is not touched).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  restore-volume-snapshot  (version 1.0.0, category 12-storage)

PURPOSE
  Create a NEW PersistentVolumeClaim from a VolumeSnapshot (the original
  claim is not touched).

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script puts saved
  volumes back into the cluster. Existing ones can be overwritten, so it
  asks first.

WHEN TO USE
  - Something was lost or broken and you have a backup.

USAGE
  Linux/macOS   ./restore-volume-snapshot.sh --name VALUE --snapshot VALUE --size VALUE [OPTIONS]
  Windows       restore-volume-snapshot.bat --name VALUE --snapshot VALUE --size VALUE [OPTIONS]
  PowerShell    .\restore-volume-snapshot.ps1 --name VALUE --snapshot VALUE --size VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the new claim to create
  --snapshot VALUE      Snapshot to restore from
  --size VALUE          Storage size, for example 1Gi

OPTIONAL ARGUMENTS
  --storage-class VALUE StorageClass for the new claim (must use the same
                        CSI driver)
  --access-mode VALUE   How the volume may be mounted [default:
                        ReadWriteOnce]
  --label VALUE         Label as KEY=VALUE (repeatable)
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
    ./restore-volume-snapshot.sh --namespace demo --name demo-data-restored --snapshot demo-data-snap --size 1Gi --dry-run
  Windows
    restore-volume-snapshot.bat --namespace demo --name demo-data-restored --snapshot demo-data-snap --size 1Gi --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get volumesnapshot.snapshot.storage.k8s.io <snapshot> -o name
  kubectl get persistentvolumeclaim <name> -o name
  kubectl apply -f <generated manifest: PersistentVolumeClaim>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  The size must be at least the snapshot's restore size.
  Restoring never replaces data in place; switching the application to the
  new claim is a separate, deliberate step.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list volumesnapshot
  get, list persistentvolumeclaim
  get, create, patch persistentvolumeclaim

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
  get-volume-snapshots, create-volume-snapshot, restore-postgresql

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
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Name of the new claim to create'
tk_arg snapshot value '' 'k8sname' 1 'Snapshot to restore from'
tk_arg size value '' 'quantity' 1 'Storage size, for example 1Gi'
tk_arg storage-class value '' 'k8sname' 0 'StorageClass for the new claim (must use the same CSI driver)'
tk_arg access-mode value 'ReadWriteOnce' 'enum:ReadWriteOnce,ReadWriteOncePod,ReadWriteMany,ReadOnlyMany' 0 'How the volume may be mounted'
tk_arg label multi '' 'kv' 0 'Label as KEY=VALUE (repeatable)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_pvc_manifest <<'TK_BLOCK_EOF' || true
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
    %{k}: %{v|q}                              #*label
spec:
  accessModes:
    - %{access-mode}
  storageClassName: %{storage-class}          #?storage-class
  resources:
    requests:
      storage: %{size}
  dataSource:                                 #?snapshot
    name: %{snapshot}                         #?snapshot
    kind: VolumeSnapshot                      #?snapshot
    apiGroup: snapshot.storage.k8s.io         #?snapshot
TK_BLOCK_EOF
TPL_pvc_manifest="${TPL_pvc_manifest%$'\n'}"

main() {
  if ! tk_ok fn tk_snapshot_support; then
    tk_fail 16 'This cluster does not support volume snapshots: the VolumeSnapshot CRDs (snapshot.storage.k8s.io) are not installed. Nothing was attempted.'
  fi
  if ! tk_ok kn get volumesnapshot.snapshot.storage.k8s.io "${OPT_SNAPSHOT}" -o name; then
    tk_fail 6 "Snapshot '${OPT_SNAPSHOT}' was not found in namespace '$(tk_value 'NS')'."
  fi
  if tk_ok kn get persistentvolumeclaim "${OPT_NAME}" -o name; then
    tk_fail 17 "A claim named '${OPT_NAME}' already exists. This script never overwrites an existing claim; choose a new name."
  fi
  tk_apply "${TPL_pvc_manifest}"
  tk_note "The new claim '${OPT_NAME}' holds a copy of the snapshot. Point the application at it (for example with a Helm value) when you are ready."
}

tk_run main
