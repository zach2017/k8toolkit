#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-pod-details.sh - Show identity, ownership, scheduling and network details of one pod.
#
# Category  : 07-pods (Pod Management)
# Operation : read-only
# Help      : ./get-pod-details.sh --help
#
# Generated from registry/07-pods.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-pod-details'
TK_PURPOSE='Show identity, ownership, scheduling and network details of one pod.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-pod-details  (version 1.0.0, category 07-pods)

PURPOSE
  Show identity, ownership, scheduling and network details of one pod.

SIMPLE EXPLANATION
  A pod is like one employee at a workstation: the place where the work
  actually happens. This script reads the current pods and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current pods.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-pod-details.sh --pod VALUE [OPTIONS]
  Windows       get-pod-details.bat --pod VALUE [OPTIONS]
  PowerShell    .\get-pod-details.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html (default: profile value, else table)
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
    ./get-pod-details.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    ./get-pod-details.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --output json
  Windows
    get-pod-details.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    get-pod-details.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --output json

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
  Environment variable values and mounted secret contents are never printed.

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
  describe-pod, get-pod-yaml, get-pod-containers, get-pod-node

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
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_rows <<'TK_BLOCK_EOF' || true
Name{{"\t"}}{{.metadata.name}}{{"\n"}}Namespace{{"\t"}}{{.metadata.namespace}}{{"\n"}}UID{{"\t"}}{{.metadata.uid}}{{"\n"}}Created{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}Owner{{"\t"}}{{range .metadata.ownerReferences}}{{.kind}}/{{.name}} {{end}}{{"\n"}}Labels{{"\t"}}{{range $k, $v := .metadata.labels}}{{$k}}={{$v}} {{end}}{{"\n"}}Service-account{{"\t"}}{{.spec.serviceAccountName}}{{"\n"}}Node{{"\t"}}{{.spec.nodeName}}{{"\n"}}Host-IP{{"\t"}}{{.status.hostIP}}{{"\n"}}Pod-IP{{"\t"}}{{.status.podIP}}{{"\n"}}Phase{{"\t"}}{{.status.phase}}{{"\n"}}QoS-class{{"\t"}}{{.status.qosClass}}{{"\n"}}Priority-class{{"\t"}}{{.spec.priorityClassName}}{{"\n"}}Restart-policy{{"\t"}}{{.spec.restartPolicy}}{{"\n"}}Containers{{"\t"}}{{range .spec.containers}}{{.name}} {{end}}{{"\n"}}Init-containers{{"\t"}}{{range .spec.initContainers}}{{.name}} {{end}}{{"\n"}}Images{{"\t"}}{{range .spec.containers}}{{.image}} {{end}}{{"\n"}}Node-selector{{"\t"}}{{range $k, $v := .spec.nodeSelector}}{{$k}}={{$v}} {{end}}{{"\n"}}Tolerations{{"\t"}}{{range .spec.tolerations}}{{.key}}:{{.effect}} {{end}}{{"\n"}}
TK_BLOCK_EOF
TPL_rows="${TPL_rows%$'\n'}"

main() {
  tk_table 'FIELD,VALUE' tpl "${TPL_rows}" pod "${OPT_POD}"
}

tk_run main
