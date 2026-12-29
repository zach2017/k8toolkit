#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-unbound-volumes.sh - List PersistentVolumeClaims and PersistentVolumes that are not Bound (Pending, Lost, Available, Released, Failed).
#
# Category  : 12-storage (Storage)
# Operation : read-only
# Help      : ./get-unbound-volumes.sh --help
#
# Generated from registry/12-storage.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-unbound-volumes'
TK_PURPOSE='List PersistentVolumeClaims and PersistentVolumes that are not Bound (Pending, Lost, Available, Released, Failed).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-unbound-volumes  (version 1.0.0, category 12-storage)

PURPOSE
  List PersistentVolumeClaims and PersistentVolumes that are not Bound
  (Pending, Lost, Available, Released, Failed).

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script reads the current
  volumes and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current volumes.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-unbound-volumes.sh [OPTIONS]
  Windows       get-unbound-volumes.bat [OPTIONS]
  PowerShell    .\get-unbound-volumes.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, json, csv, yaml, markdown,
                        html, text (default: profile value, else table)
  --output-file VALUE   Save the result to this file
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
    ./get-unbound-volumes.sh
    ./get-unbound-volumes.sh --output json
  Windows
    get-unbound-volumes.bat
    get-unbound-volumes.bat --output json

EXPECTED OUTPUT
  One row per claim or volume that is not Bound. An empty table means every
  claim has its volume.

WHAT IT RUNS
  kubectl get persistentvolumeclaims,persistentvolumes --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A Pending claim usually means: no default StorageClass, a misspelled
  class, no capacity, or a WaitForFirstConsumer class that is waiting for a
  pod.
  A Released volume holds the data of a deleted claim.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list persistentvolumeclaims,persistentvolumes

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

RELATED SCRIPTS
  get-persistent-volume-claims, get-storage-classes, diagnose-storage,
  diagnose-pending-pod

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
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_unbound_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne .status.phase "Bound"}}{{.kind}}{{"\t"}}{{or .metadata.namespace "-"}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{.status.phase}}{{"\t"}}{{if eq .kind "PersistentVolume"}}{{.spec.capacity.storage}}{{else}}{{.spec.resources.requests.storage}}{{end}}{{"\t"}}{{or .spec.storageClassName ""}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_unbound_rows="${TPL_unbound_rows%$'\n'}"

main() {
  tk_table 'KIND,NAMESPACE,NAME,STATUS,SIZE,STORAGECLASS,AGE:age' ctpl "${TPL_unbound_rows}" 'persistentvolumeclaims,persistentvolumes' --all-namespaces
}

tk_run main
