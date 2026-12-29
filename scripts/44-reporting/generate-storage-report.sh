#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# generate-storage-report.sh - Write a report of a namespace's storage - claims, volumes, classes and which pods use them.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : ./generate-storage-report.sh --help
#
# Generated from registry/44-reporting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='generate-storage-report'
TK_PURPOSE='Write a report of a namespace'\''s storage - claims, volumes, classes and which pods use them.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  generate-storage-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a report of a namespace's storage - claims, volumes, classes and
  which pods use them.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-storage-report.sh [OPTIONS]
  Windows       generate-storage-report.bat [OPTIONS]
  PowerShell    .\generate-storage-report.ps1 [OPTIONS]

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
    ./generate-storage-report.sh --namespace database --output-file ./reports/storage-database.md
  Windows
    generate-storage-report.bat --namespace database --output-file .\reports/storage-database.md

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get persistentvolumeclaims -o go-template=<fields>
  kubectl get storageclasses -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get customresourcedefinition volumesnapshots.snapshot.storage.k8s.io -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  Used space inside a volume is not visible to the Kubernetes API. With the
  monitoring stack use the query kubelet_volume_stats_used_bytes
  (docs/prometheus/Prometheus-Queries-and-Troubleshooting.md).
  Reclaim policy Delete means: deleting the claim deletes the data.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list persistentvolumeclaims
  get, list storageclasses
  get, list pods
  get, list customresourcedefinition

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
  diagnose-storage, get-persistent-volume-claims, get-storage-classes,
  backup-persistent-data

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
  docs/10-Script-Reference.md
  https://kubernetes.io/docs/reference/kubectl/quick-reference/
  https://prometheus.io/docs/prometheus/latest/querying/basics/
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

IFS= read -r -d '' TPL_pvc_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}  {{.status.phase}}  {{.spec.resources.requests.storage}}  class {{with .spec.storageClassName}}{{.}}{{else}}(default){{end}}  {{range .spec.accessModes}}{{.}} {{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_pvc_rows="${TPL_pvc_rows%$'\n'}"

IFS= read -r -d '' TPL_pvc_unbound <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_pvc_unbound="${TPL_pvc_unbound%$'\n'}"

main() {
  tk_report 'Storage report'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Generated "$(tk_value 'NOW')"
  tk_stat PersistentVolumeClaims claims count kn get persistentvolumeclaims -o name
  tk_evidence 'Claims (name, phase, size, class, access)' tpl "${TPL_pvc_rows}" persistentvolumeclaims
  tk_evidence 'StorageClasses (name: provisioner, reclaim policy, binding, expandable)' ctpl '{{range .items}}{{.metadata.name}}: {{.provisioner}}, {{.reclaimPolicy}}, {{.volumeBindingMode}}, expand={{or .allowVolumeExpansion false}}{{"\n"}}{{end}}' storageclasses
  tk_evidence 'Pods and the claims they mount (pod: claims)' tpl '{{range .items}}{{$n := .metadata.name}}{{$c := ""}}{{range .spec.volumes}}{{with .persistentVolumeClaim}}{{$c = printf "%s%s " $c .claimName}}{{end}}{{end}}{{if $c}}{{$n}}: {{$c}}{{"\n"}}{{end}}{{end}}' pods
  tk_check 'Every claim is Bound' empty '' 15 'Claims without a volume.' diagnose-storage tpl "${TPL_pvc_unbound}" persistentvolumeclaims
  tk_wcheck 'Volume snapshots are available in this cluster' ok '' 20 'No VolumeSnapshot CRD: volumes cannot be snapshotted. Use application-level backups (backup-postgresql).' backup-persistent-data k get customresourcedefinition volumesnapshots.snapshot.storage.k8s.io -o name
  tk_endreport
}

tk_run main
