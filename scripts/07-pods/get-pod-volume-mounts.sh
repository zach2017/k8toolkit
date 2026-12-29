#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-pod-volume-mounts.sh - List where each container mounts its volumes, and the kind of each volume.
#
# Category  : 07-pods (Pod Management)
# Operation : read-only
# Help      : ./get-pod-volume-mounts.sh --help
#
# Generated from registry/07-pods.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-pod-volume-mounts'
TK_PURPOSE='List where each container mounts its volumes, and the kind of each volume.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-pod-volume-mounts  (version 1.0.0, category 07-pods)

PURPOSE
  List where each container mounts its volumes, and the kind of each volume.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script reads the current
  volumes and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current volumes.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-pod-volume-mounts.sh --pod VALUE [OPTIONS]
  Windows       get-pod-volume-mounts.bat --pod VALUE [OPTIONS]
  PowerShell    .\get-pod-volume-mounts.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text (default: profile value,
                        else table)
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
    ./get-pod-volume-mounts.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
  Windows
    get-pod-volume-mounts.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get pod <pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Only names and paths are shown. Secret and ConfigMap contents are never
  read.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pod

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

RELATED SCRIPTS
  check-volume-mounts, get-persistent-volume-claims, get-host-path-volumes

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
  https://kubernetes.io/docs/concepts/workloads/pods/
  https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
============================================================
TK_HELP_EOF

tk_begin
tk_arg pod value '' 'k8sname' 1 'Pod name'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,text' 0 'Output format: table, text (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_mounts <<'TK_BLOCK_EOF' || true
{{range $c := .spec.containers}}{{range $c.volumeMounts}}{{$c.name}}{{"\t"}}{{.name}}{{"\t"}}{{.mountPath}}{{"\t"}}{{.readOnly}}{{"\t"}}{{.subPath}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_mounts="${TPL_mounts%$'\n'}"

IFS= read -r -d '' TPL_vols <<'TK_BLOCK_EOF' || true
{{range .spec.volumes}}{{$e := printf "%v" .emptyDir}}{{$pr := printf "%v" .projected}}{{.name}}{{"\t"}}{{if .persistentVolumeClaim}}PersistentVolumeClaim{{"\t"}}{{.persistentVolumeClaim.claimName}}{{else if .configMap}}ConfigMap{{"\t"}}{{.configMap.name}}{{else if .secret}}Secret{{"\t"}}{{.secret.secretName}}{{else if and (ne $e "<nil>") (ne $e "<no value>")}}EmptyDir{{"\t"}}{{else if .hostPath}}HostPath{{"\t"}}{{.hostPath.path}}{{else if and (ne $pr "<nil>") (ne $pr "<no value>")}}Projected{{"\t"}}{{else if .csi}}CSI{{"\t"}}{{.csi.driver}}{{else}}Other{{"\t"}}{{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_vols="${TPL_vols%$'\n'}"

main() {
  tk_table 'CONTAINER,VOLUME,MOUNT-PATH,READ-ONLY,SUB-PATH' tpl "${TPL_mounts}" pod "${OPT_POD}"
  tk_note ''
  tk_table 'VOLUME,KIND,SOURCE' tpl "${TPL_vols}" pod "${OPT_POD}"
}

tk_run main
