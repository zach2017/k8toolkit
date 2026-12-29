#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-volume-mounts.sh - Check that the claims pods want to mount exist and are bound, and show mount errors from recent events.
#
# Category  : 12-storage (Storage)
# Operation : read-only
# Help      : ./check-volume-mounts.sh --help
#
# Generated from registry/12-storage.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-volume-mounts'
TK_PURPOSE='Check that the claims pods want to mount exist and are bound, and show mount errors from recent events.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-volume-mounts  (version 1.0.0, category 12-storage)

PURPOSE
  Check that the claims pods want to mount exist and are bound, and show
  mount errors from recent events.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script inspects the
  volumes and tells you PASS or FAIL for each thing it looked at. It only
  looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-volume-mounts.sh [OPTIONS]
  Windows       check-volume-mounts.bat [OPTIONS]
  PowerShell    .\check-volume-mounts.ps1 [OPTIONS]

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
    ./check-volume-mounts.sh --namespace demo
    ./check-volume-mounts.sh --namespace demo --output json
  Windows
    check-volume-mounts.bat --namespace demo
    check-volume-mounts.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods -o go-template=<fields>
  kubectl get pods,persistentvolumeclaims -o go-template=<fields>
  kubectl get events --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Secret and ConfigMap volumes are not listed here; a missing Secret or
  ConfigMap shows up as a FailedMount event.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list pods,persistentvolumeclaims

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
  get-pod-volume-mounts, get-unbound-volumes, diagnose-storage,
  check-storage-capacity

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

IFS= read -r -d '' TPL_claim_uses <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .spec.volumes}}{{with .persistentVolumeClaim}}{{$n}} -> {{.claimName}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_claim_uses="${TPL_claim_uses%$'\n'}"

IFS= read -r -d '' TPL_claim_problems <<'TK_BLOCK_EOF' || true
{{$all := .items}}{{range $pod := .items}}{{if eq $pod.kind "Pod"}}{{range $pod.spec.volumes}}{{with .persistentVolumeClaim}}{{$claim := .claimName}}{{$state := "missing"}}{{range $all}}{{if and (eq .kind "PersistentVolumeClaim") (eq .metadata.name $claim) (eq .metadata.namespace $pod.metadata.namespace)}}{{$state = .status.phase}}{{end}}{{end}}{{if ne $state "Bound"}}pod {{$pod.metadata.name}}: claim {{$claim}} is {{$state}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_claim_problems="${TPL_claim_problems%$'\n'}"

IFS= read -r -d '' TPL_mount_events <<'TK_BLOCK_EOF' || true
{{range .items}}{{if or (eq .reason "FailedMount") (eq .reason "FailedAttachVolume") (eq .reason "FailedMapVolume") (eq .reason "ProvisioningFailed")}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.200s" .message}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_mount_events="${TPL_mount_events%$'\n'}"

main() {
  tk_report 'Volume mount check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_evidence 'Pods and the claims they mount' tpl "${TPL_claim_uses}" pods
  tk_check 'Every claim that a pod mounts exists and is Bound' empty '' 15 'A pod cannot start while a claim it mounts is missing or not Bound.' 'get-unbound-volumes describe-persistent-volume-claim get-storage-classes' tpl "${TPL_claim_problems}" 'pods,persistentvolumeclaims'
  tk_wcheck 'No mount, attach or provisioning errors in recent events' empty '' 15 'The storage system reported errors. The newest messages are shown.' 'get-pod-events diagnose-storage check-aks-disk-csi' last 10 tpl "${TPL_mount_events}" events --sort-by=.lastTimestamp
  tk_endreport
}

tk_run main
