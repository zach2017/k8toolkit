#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-volume-snapshot.sh - Create a VolumeSnapshot of a PersistentVolumeClaim, after checking that the cluster supports snapshots.
#
# Category  : 12-storage (Storage)
# Operation : CHANGE (modifies resources)
# Help      : ./create-volume-snapshot.sh --help
#
# Generated from registry/12-storage.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-volume-snapshot'
TK_PURPOSE='Create a VolumeSnapshot of a PersistentVolumeClaim, after checking that the cluster supports snapshots.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-volume-snapshot  (version 1.0.0, category 12-storage)

PURPOSE
  Create a VolumeSnapshot of a PersistentVolumeClaim, after checking that
  the cluster supports snapshots.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script creates new
  volumes from the options you give it.

WHEN TO USE
  - You need a new volume.

USAGE
  Linux/macOS   ./create-volume-snapshot.sh --name VALUE --claim VALUE [OPTIONS]
  Windows       create-volume-snapshot.bat --name VALUE --claim VALUE [OPTIONS]
  PowerShell    .\create-volume-snapshot.ps1 --name VALUE --claim VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name for the snapshot
  --claim VALUE         Claim to snapshot

OPTIONAL ARGUMENTS
  --snapshot-class VALUE
                        VolumeSnapshotClass (default: the cluster default)
  --wait                Wait until the snapshot is ready to use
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
    ./create-volume-snapshot.sh --namespace demo --name demo-data-snap --claim demo-data --dry-run
    ./create-volume-snapshot.sh --namespace demo --name demo-data-snap --claim demo-data --wait
  Windows
    create-volume-snapshot.bat --namespace demo --name demo-data-snap --claim demo-data --dry-run
    create-volume-snapshot.bat --namespace demo --name demo-data-snap --claim demo-data --wait

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get persistentvolumeclaim <claim> -o name
  kubectl apply -f <generated manifest: VolumeSnapshot>
  kubectl wait --for=jsonpath={.status.readyToUse}=true
  volumesnapshot.snapshot.storage.k8s.io/<name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  On cloud clusters a snapshot is stored and billed by the cloud provider.
  A snapshot is taken while the application may be writing. It is
  crash-consistent, not application-consistent.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list persistentvolumeclaim
  get, create, patch volumesnapshot
  get, watch volumesnapshot.snapshot.storage.k8s.io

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
  get-volume-snapshots, restore-volume-snapshot, backup-postgresql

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
tk_arg name value '' 'k8sname' 1 'Name for the snapshot'
tk_arg claim value '' 'k8sname' 1 'Claim to snapshot'
tk_arg snapshot-class value '' 'k8sname' 0 'VolumeSnapshotClass (default: the cluster default)'
tk_arg wait flag '' '' 0 'Wait until the snapshot is ready to use'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_snapshot_manifest <<'TK_BLOCK_EOF' || true
apiVersion: snapshot.storage.k8s.io/v1
kind: VolumeSnapshot
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  volumeSnapshotClassName: %{snapshot-class}  #?snapshot-class
  source:
    persistentVolumeClaimName: %{claim}
TK_BLOCK_EOF
TPL_snapshot_manifest="${TPL_snapshot_manifest%$'\n'}"

main() {
  if ! tk_ok fn tk_snapshot_support; then
    tk_fail 16 'This cluster does not support volume snapshots: the VolumeSnapshot CRDs (snapshot.storage.k8s.io) are not installed. Nothing was attempted.'
  fi
  if ! tk_ok kn get persistentvolumeclaim "${OPT_CLAIM}" -o name; then
    tk_fail 6 "Claim '${OPT_CLAIM}' was not found in namespace '$(tk_value 'NS')'."
  fi
  tk_apply "${TPL_snapshot_manifest}"
  if [ -n "${OPT_WAIT}" ] && [ -z "${OPT_DRY_RUN}" ]; then
    tk_wait '--for=jsonpath={.status.readyToUse}=true' "volumesnapshot.snapshot.storage.k8s.io/${OPT_NAME}"
  fi
  tk_note 'For a consistent database snapshot, stop writes first or use the database'\''s own backup (backup-postgresql).'
}

tk_run main
