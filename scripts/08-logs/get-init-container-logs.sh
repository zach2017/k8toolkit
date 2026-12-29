#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-init-container-logs.sh - Print the logs of the init containers of a pod.
#
# Category  : 08-logs (Logs)
# Operation : read-only
# Help      : ./get-init-container-logs.sh --help
#
# Generated from registry/08-logs.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-init-container-logs'
TK_PURPOSE='Print the logs of the init containers of a pod.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-init-container-logs  (version 1.0.0, category 08-logs)

PURPOSE
  Print the logs of the init containers of a pod.

SIMPLE EXPLANATION
  Init containers are the opening checklist a store runs before the doors
  open: unlock, switch on the lights, count the till. Only when every step
  has finished does the real work start. This script shows what each of
  those opening steps wrote down.

WHEN TO USE
  - A pod is stuck in Init:Error or Init:CrashLoopBackOff.
  - You want to see what a database-migration or wait-for-dependency init
    container printed.

USAGE
  Linux/macOS   ./get-init-container-logs.sh --pod VALUE [OPTIONS]
  Windows       get-init-container-logs.bat --pod VALUE [OPTIONS]
  PowerShell    .\get-init-container-logs.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --since VALUE         Only logs newer than this, for example 30m
  --since-time VALUE    Only logs after this RFC 3339 time
  --tail VALUE          Number of most recent lines [default: 200]
  --previous            Read the logs of the previous (crashed) container
  --timestamps          Add a timestamp to every line
  --container VALUE     Container name (default: the pod's first container)
  --all-containers      Include every container of the pod
  --search VALUE        Only lines that match this text or regular
                        expression
  --exclude VALUE       Drop lines that match this text or regular
                        expression
  --severity VALUE      Only lines of this log level
  --max-pods VALUE      Read at most this many pods [default: 20]
  --no-mask             Show log lines exactly as written (by default values
                        that look like passwords or tokens are replaced with
                        ***)
  --follow              Keep streaming new lines until Ctrl+C
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json (default: profile value,
                        else text)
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
    ./get-init-container-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    ./get-init-container-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --container istio-init
  Windows
    get-init-container-logs.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    get-init-container-logs.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --container istio-init

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl logs <pod> [--since --tail --previous --timestamps -c <container>]
  kubectl get pod <pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods
  get pods/log
  get, list pod

COMMON ERRORS
  - No logs because the container has not started: see get-pod-events.
  - 'previous terminated container not found': the container never
    restarted; run without --previous.
  - Forbidden (exit 5): your account needs the pods/log permission in this
    namespace.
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
  get-pod-containers, get-pod-status, get-pod-events, diagnose-pod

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/concepts/cluster-administration/logging/
  https://kubernetes.io/docs/reference/kubectl/generated/kubectl_logs/
============================================================
TK_HELP_EOF

tk_begin
tk_arg pod value '' 'k8sname' 1 'Pod name'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg since value '' 'duration' 0 'Only logs newer than this, for example 30m'
tk_arg since-time value '' 'time' 0 'Only logs after this RFC 3339 time'
tk_arg tail value '200' 'int' 0 'Number of most recent lines'
tk_arg previous flag '' '' 0 'Read the logs of the previous (crashed) container'
tk_arg timestamps flag '' '' 0 'Add a timestamp to every line'
tk_arg container value '' 'k8sname' 0 'Container name (default: the pod'\''s first container)'
tk_arg all-containers flag '' '' 0 'Include every container of the pod'
tk_arg search value '' 'regex' 0 'Only lines that match this text or regular expression'
tk_arg exclude value '' 'regex' 0 'Drop lines that match this text or regular expression'
tk_arg severity value '' 'enum:ERROR,WARN,INFO,DEBUG' 0 'Only lines of this log level'
tk_arg max-pods value '20' 'posint' 0 'Read at most this many pods'
tk_arg no-mask flag '' '' 0 'Show log lines exactly as written (by default values that look like passwords or tokens are replaced with ***)'
tk_arg follow flag '' '' 0 'Keep streaming new lines until Ctrl+C'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json' 0 'Output format: text, json (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_init_names <<'TK_BLOCK_EOF' || true
{{range .spec.initContainers}}{{.name}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_init_names="${TPL_init_names%$'\n'}"

main() {
  local _i _k _v
  if [ -n "${OPT_CONTAINER}" ]; then
    tk_logs pod "${OPT_POD}"
  else
    OPT_INITS="$(tk_get tpl "${TPL_init_names}" pod "${OPT_POD}")" || exit $?
    if [ -z "${OPT_INITS}" ]; then
      tk_note "Pod '${OPT_POD}' has no init containers."
    fi
    while IFS= read -r _i; do
      [ -z "$_i" ] && continue
      _k="${_i%%=*}"; _v="${_i#*=}"
      tk_note "----- init container: ${_i} -----"
      OPT_CONTAINER="${_i}"
      tk_logs pod "${OPT_POD}"
    done < <(tk_items "${OPT_INITS}")
  fi
}

tk_run main
