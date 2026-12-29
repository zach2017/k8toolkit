#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-storage-classes.sh - List StorageClasses with provisioner, reclaim policy and which one is the default.
#
# Category  : 12-storage (Storage)
# Operation : read-only
# Help      : ./get-storage-classes.sh --help
#
# Generated from registry/12-storage.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-storage-classes'
TK_PURPOSE='List StorageClasses with provisioner, reclaim policy and which one is the default.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-storage-classes  (version 1.0.0, category 12-storage)

PURPOSE
  List StorageClasses with provisioner, reclaim policy and which one is the
  default.

SIMPLE EXPLANATION
  A StorageClass is a kind of shelf you can order from the warehouse: fast
  and expensive, slow and cheap, shared or private. A claim names the class
  it wants; the class decides how the disk is made and what happens to it
  when the claim is deleted.

WHEN TO USE
  - You want to see the current volumes.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-storage-classes.sh [OPTIONS]
  Windows       get-storage-classes.bat [OPTIONS]
  PowerShell    .\get-storage-classes.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --selector VALUE      Label selector, for example app=grocery-api
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./get-storage-classes.sh
    ./get-storage-classes.sh --output json
  Windows
    get-storage-classes.bat
    get-storage-classes.bat --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: NAME, PROVISIONER, DEFAULT,
  RECLAIM-POLICY, BINDING-MODE, EXPANSION, AGE.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get storageclasses [--selector=<selector>] -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  RECLAIM-POLICY Delete means the disk and its data are destroyed when the
  claim is deleted. Retain keeps the disk.
  BINDING-MODE WaitForFirstConsumer creates the disk only when a pod needs
  it, in that pod's zone.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list storageclasses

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
  get-persistent-volume-claims, get-persistent-volumes,
  get-cluster-storage-info, get-aks-storage-classes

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
tk_arg selector value '' 'selector' 0 'Label selector, for example app=grocery-api'
tk_arg watch flag '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
tk_arg interval value '5' 'posint' 0 'Seconds between refreshes'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\t"}}{{.provisioner}}{{"\t"}}{{with .metadata.annotations}}{{index . "storageclass.kubernetes.io/is-default-class"}}{{end}}{{"\t"}}{{.reclaimPolicy}}{{"\t"}}{{.volumeBindingMode}}{{"\t"}}{{.allowVolumeExpansion}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rows="${TPL_rows%$'\n'}"

main() {
  local a
  a=('NAME,PROVISIONER,DEFAULT,RECLAIM-POLICY,BINDING-MODE,EXPANSION,AGE:age' "${TPL_rows}" storageclasses)
  [ -n "${OPT_SELECTOR}" ] && a+=("--selector=${OPT_SELECTOR}")
  tk_clist "${a[@]}"
}

tk_run main
