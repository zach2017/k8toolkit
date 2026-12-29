#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-aks-storage-classes.sh - List the storage classes of an AKS cluster and explain the built-in Azure ones.
#
# Category  : 19-azure-aks (Azure AKS)
# Operation : read-only
# Help      : ./get-aks-storage-classes.sh --help
#
# Generated from registry/19-azure-aks.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-aks-storage-classes'
TK_PURPOSE='List the storage classes of an AKS cluster and explain the built-in Azure ones.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-aks-storage-classes  (version 1.0.0, category 19-azure-aks)

PURPOSE
  List the storage classes of an AKS cluster and explain the built-in Azure
  ones.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script reads the current
  volumes and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current volumes.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-aks-storage-classes.sh [OPTIONS]
  Windows       get-aks-storage-classes.bat [OPTIONS]
  PowerShell    .\get-aks-storage-classes.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./get-aks-storage-classes.sh
    ./get-aks-storage-classes.sh --output json
  Windows
    get-aks-storage-classes.bat
    get-aks-storage-classes.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get storageclasses -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read-only: nothing in Azure or in the cluster is changed.
  Disks and file shares created through these classes are billed by Azure.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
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
  get-storage-classes, check-aks-disk-csi, check-aks-file-csi,
  create-persistent-volume-claim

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
  docs/08-Azure-AKS-Guide.md
  https://learn.microsoft.com/azure/aks/
  https://learn.microsoft.com/cli/azure/aks
  https://learn.microsoft.com/azure/aks/concepts-identity
  https://azure.github.io/kubelogin/
============================================================
TK_HELP_EOF

tk_begin
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_sc_azure <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}: {{.provisioner}} (reclaim {{.reclaimPolicy}}, binding {{.volumeBindingMode}}, expansion {{.allowVolumeExpansion}}){{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_sc_azure="${TPL_sc_azure%$'\n'}"

main() {
  local _i _k _v
  tk_report 'AKS storage classes'
  tk_evidence 'Storage classes' ctpl "${TPL_sc_azure}" storageclasses
  tk_section 'The built-in classes'
  tk_infoline 'managed-csi (default): Azure Disk, Standard SSD. One pod at a time (ReadWriteOnce). Good for PostgreSQL in the demo.'
  tk_infoline 'managed-csi-premium: Azure Disk, Premium SSD. Faster and more expensive; needs a VM size that supports premium disks.'
  tk_infoline 'azurefile-csi / azurefile-csi-premium: Azure Files. Many pods can mount it at once (ReadWriteMany). Not a good home for a database.'
  tk_infoline 'Reclaim policy Delete removes the Azure disk when the claim is deleted. Use a Retain class for data you must keep.'
  tk_infoline 'A disk lives in one availability zone. A pod using it can only run on a node in that zone.'
  tk_endreport
}

tk_run main
