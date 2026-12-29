#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# expand-persistent-volume-claim.sh - Increase the size of a PersistentVolumeClaim (shrinking is not possible).
#
# Category  : 12-storage (Storage)
# Operation : CHANGE (modifies resources)
# Help      : ./expand-persistent-volume-claim.sh --help
#
# Generated from registry/12-storage.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='expand-persistent-volume-claim'
TK_PURPOSE='Increase the size of a PersistentVolumeClaim (shrinking is not possible).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  expand-persistent-volume-claim  (version 1.0.0, category 12-storage)

PURPOSE
  Increase the size of a PersistentVolumeClaim (shrinking is not possible).

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script asks for more
  storage.

WHEN TO USE
  - A volume is filling up.

USAGE
  Linux/macOS   ./expand-persistent-volume-claim.sh --name VALUE --size VALUE [OPTIONS]
  Windows       expand-persistent-volume-claim.bat --name VALUE --size VALUE [OPTIONS]
  PowerShell    .\expand-persistent-volume-claim.ps1 --name VALUE --size VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Claim name
  --size VALUE          Storage size, for example 1Gi

OPTIONAL ARGUMENTS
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
    ./expand-persistent-volume-claim.sh --namespace demo --name demo-data --size 2Gi --dry-run
    ./expand-persistent-volume-claim.sh --namespace demo --name demo-data --size 2Gi
  Windows
    expand-persistent-volume-claim.bat --namespace demo --name demo-data --size 2Gi --dry-run
    expand-persistent-volume-claim.bat --namespace demo --name demo-data --size 2Gi

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get persistentvolumeclaim <name> -o go-template=<fields>
  kubectl get storageclass <sc> -o go-template=<fields>
  kubectl patch persistentvolumeclaim <name> --type=merge --patch-file=<tmp>/expand.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  On cloud clusters a larger disk costs more.
  A request smaller than the current size is rejected by Kubernetes.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list persistentvolumeclaim
  get, list storageclass
  patch persistentvolumeclaim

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
  describe-persistent-volume-claim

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
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_expand_patch <<'TK_BLOCK_EOF' || true
{"spec":{"resources":{"requests":{"storage":%{size|q}}}}}
TK_BLOCK_EOF
TPL_expand_patch="${TPL_expand_patch%$'\n'}"

main() {
  OPT_SC="$(tk_get tpl '{{or .spec.storageClassName ""}}' persistentvolumeclaim "${OPT_NAME}")" || exit $?
  OPT_CURRENT="$(tk_get tpl '{{.spec.resources.requests.storage}}' persistentvolumeclaim "${OPT_NAME}")" || exit $?
  if [ -n "${OPT_SC}" ]; then
    OPT_EXP="$(tk_get_try ctpl '{{printf "%v" .allowVolumeExpansion}}' storageclass "${OPT_SC}")"
    if [ "${OPT_EXP}" != true ]; then
      tk_fail 16 "StorageClass '${OPT_SC}' does not allow volume expansion (allowVolumeExpansion is not true). The claim cannot be resized in place."
    fi
  fi
  tk_note "Current size request: ${OPT_CURRENT}. New size request: ${OPT_SIZE}. A volume can only grow."
  tk_render_to "$(tk_value 'TMP')/expand.json" "${TPL_expand_patch}"
  tk_mutate "Expand persistentvolumeclaim/${OPT_NAME} from ${OPT_CURRENT} to ${OPT_SIZE}" patch persistentvolumeclaim "${OPT_NAME}" --type=merge "--patch-file=$(tk_value 'TMP')/expand.json"
  tk_note 'Some storage drivers finish the resize only after the pod using the volume is restarted. Check with describe-persistent-volume-claim.'
}

tk_run main
