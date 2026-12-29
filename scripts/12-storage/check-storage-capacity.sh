#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-storage-capacity.sh - Check that a default StorageClass exists, that claims are provisioned and that nodes are not short of disk.
#
# Category  : 12-storage (Storage)
# Operation : read-only
# Help      : ./check-storage-capacity.sh --help
#
# Generated from registry/12-storage.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-storage-capacity'
TK_PURPOSE='Check that a default StorageClass exists, that claims are provisioned and that nodes are not short of disk.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-storage-capacity  (version 1.0.0, category 12-storage)

PURPOSE
  Check that a default StorageClass exists, that claims are provisioned and
  that nodes are not short of disk.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script inspects the
  volumes and tells you PASS or FAIL for each thing it looked at. It only
  looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-storage-capacity.sh [OPTIONS]
  Windows       check-storage-capacity.bat [OPTIONS]
  PowerShell    .\check-storage-capacity.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./check-storage-capacity.sh --namespace demo
    ./check-storage-capacity.sh --namespace demo --output json
  Windows
    check-storage-capacity.bat --namespace demo
    check-storage-capacity.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get storageclasses -o go-template=<fields>
  kubectl get persistentvolumeclaims -o go-template=<fields>
  kubectl get nodes -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list storageclasses
  get, list persistentvolumeclaims
  get, list nodes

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
  get-persistent-volume-claims, get-node-pressure, check-node-storage,
  query-prometheus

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
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_default_class <<'TK_BLOCK_EOF' || true
{{range .items}}{{with .metadata.annotations}}{{if eq (printf "%v" (index . "storageclass.kubernetes.io/is-default-class")) "true"}}x{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_default_class="${TPL_default_class%$'\n'}"

IFS= read -r -d '' TPL_default_class_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{with .metadata.annotations}}{{if eq (printf "%v" (index . "storageclass.kubernetes.io/is-default-class")) "true"}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_default_class_names="${TPL_default_class_names%$'\n'}"

IFS= read -r -d '' TPL_claim_sizes <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}: requested {{.spec.resources.requests.storage}}, provisioned {{or .status.capacity.storage "-"}}, class {{or .spec.storageClassName "-"}}, {{.status.phase}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_claim_sizes="${TPL_claim_sizes%$'\n'}"

IFS= read -r -d '' TPL_pending_claims <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}} (class {{or .spec.storageClassName "default"}}, {{.spec.resources.requests.storage}}){{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_pending_claims="${TPL_pending_claims%$'\n'}"

IFS= read -r -d '' TPL_node_storage <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}: ephemeral storage allocatable {{index .status.allocatable "ephemeral-storage"}}{{range .status.conditions}}{{if eq .type "DiskPressure"}}, DiskPressure={{.status}}{{end}}{{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_node_storage="${TPL_node_storage%$'\n'}"

main() {
  local _i _k _v
  tk_report 'Storage capacity check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_wcheck 'Exactly one default StorageClass exists' eq x 8 'Claims without a storage class name need exactly one default class. None: such claims stay Pending. Several: the result depends on the Kubernetes version.' get-storage-classes ctpl "${TPL_default_class}" storageclasses
  tk_show 'Default StorageClass' ctpl "${TPL_default_class_names}" storageclasses
  tk_evidence 'Claims in the namespace (requested and provisioned size)' tpl "${TPL_claim_sizes}" persistentvolumeclaims
  tk_wcheck 'No claim is waiting for a volume' empty '' 15 'These claims have no volume yet.' 'get-unbound-volumes describe-persistent-volume-claim' tpl "${TPL_pending_claims}" persistentvolumeclaims
  tk_evidence 'Node disk (ephemeral storage and DiskPressure)' ctpl "${TPL_node_storage}" nodes
  tk_wcheck 'No node reports DiskPressure' nomatch DiskPressure=True 15 'A node is short of disk space and may evict pods.' 'get-node-pressure check-node-storage' ctpl "${TPL_node_storage}" nodes
  tk_infoline 'How full a volume is cannot be read from the Kubernetes API. With Prometheus use: query-prometheus --query kubelet_volume_stats_used_bytes'
  tk_endreport
}

tk_run main
