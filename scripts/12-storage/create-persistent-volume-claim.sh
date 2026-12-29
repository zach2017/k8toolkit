#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-persistent-volume-claim.sh - Create or update a PersistentVolumeClaim (a request for a disk).
#
# Category  : 12-storage (Storage)
# Operation : CHANGE (modifies resources)
# Help      : ./create-persistent-volume-claim.sh --help
#
# Generated from registry/12-storage.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-persistent-volume-claim'
TK_PURPOSE='Create or update a PersistentVolumeClaim (a request for a disk).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-persistent-volume-claim  (version 1.0.0, category 12-storage)

PURPOSE
  Create or update a PersistentVolumeClaim (a request for a disk).

SIMPLE EXPLANATION
  A claim is an order form: 'I need 1 Gi of storage that one pod can write
  to.' The cluster's storage system fills the order with a real disk. The
  pod then mounts the claim by name and never needs to know where the disk
  physically lives.

WHEN TO USE
  - You need a new volume.

USAGE
  Linux/macOS   ./create-persistent-volume-claim.sh --name VALUE --size VALUE [OPTIONS]
  Windows       create-persistent-volume-claim.bat --name VALUE --size VALUE [OPTIONS]
  PowerShell    .\create-persistent-volume-claim.ps1 --name VALUE --size VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Claim name
  --size VALUE          Storage size, for example 1Gi

OPTIONAL ARGUMENTS
  --storage-class VALUE StorageClass to use (default: the cluster default
                        class)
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
    ./create-persistent-volume-claim.sh --namespace demo --name demo-data --size 1Gi
    ./create-persistent-volume-claim.sh --namespace demo --name demo-data --size 5Gi --storage-class standard --dry-run
  Windows
    create-persistent-volume-claim.bat --namespace demo --name demo-data --size 1Gi
    create-persistent-volume-claim.bat --namespace demo --name demo-data --size 5Gi --storage-class standard --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: PersistentVolumeClaim>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  On cloud clusters a claim creates a real, billable disk.
  Most fields of a claim cannot be changed later. The size can be increased
  with expand-persistent-volume-claim when the storage class allows it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  get-persistent-volume-claims, get-storage-classes,
  expand-persistent-volume-claim, delete-persistent-volume-claim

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
tk_arg name value '' 'k8sname' 1 'Claim name'
tk_arg size value '' 'quantity' 1 'Storage size, for example 1Gi'
tk_arg storage-class value '' 'k8sname' 0 'StorageClass to use (default: the cluster default class)'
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
  tk_apply "${TPL_pvc_manifest}"
  tk_note 'A claim with a WaitForFirstConsumer storage class stays Pending until a pod uses it. That is normal.'
}

tk_run main
