#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# delete-persistent-volume-claim.sh - Delete a PersistentVolumeClaim after an explicit confirmation; this can destroy the stored data.
#
# Category  : 12-storage (Storage)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : ./delete-persistent-volume-claim.sh --help
#
# Generated from registry/12-storage.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='delete-persistent-volume-claim'
TK_PURPOSE='Delete a PersistentVolumeClaim after an explicit confirmation; this can destroy the stored data.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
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
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Claim name'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_explicit name
  OPT_PHASE="$(tk_get tpl '{{.status.phase}}' persistentvolumeclaim "${OPT_NAME}")" || exit $?
  OPT_PV="$(tk_get_try tpl '{{or .spec.volumeName ""}}' persistentvolumeclaim "${OPT_NAME}")"
  if [ -n "${OPT_PV}" ]; then
    OPT_RECLAIM="$(tk_get_try ctpl '{{.spec.persistentVolumeReclaimPolicy}}' persistentvolume "${OPT_PV}")"
    if [ "${OPT_RECLAIM}" = Delete ]; then
      tk_warn 'The volume'\''s reclaim policy is Delete: the disk AND ITS DATA will be destroyed. There is no undo. Back up first (backup-postgresql, create-volume-snapshot).'
    else
      tk_note "The volume's reclaim policy is '${OPT_RECLAIM}': the disk is kept after the claim is deleted, but a new claim will not reuse it automatically."
    fi
  fi
  OPT_USERS="$(tk_get_try grep . tpl "{{range .items}}{{\$n := .metadata.name}}{{range .spec.volumes}}{{with .persistentVolumeClaim}}{{if eq .claimName \"${OPT_NAME}\"}}{{\$n}} {{end}}{{end}}{{end}}{{end}}" pods)"
  if [ -n "${OPT_USERS}" ]; then
    tk_warn "Pods still use this claim: ${OPT_USERS}. Kubernetes will keep the claim in 'Terminating' until those pods are gone."
  fi
  tk_confirm_name "${OPT_NAME}" "Delete persistentvolumeclaim/${OPT_NAME} (status ${OPT_PHASE}) in namespace $(tk_value 'NS')."
  OPT_YES=true
  tk_destroy "Delete persistentvolumeclaim/${OPT_NAME}" delete persistentvolumeclaim "${OPT_NAME}" --wait=false
}

tk_run main
