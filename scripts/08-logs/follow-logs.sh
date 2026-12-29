#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# follow-logs.sh - Stream new log lines of a pod or of pods matching a selector until Ctrl+C or the time limit.
#
# Category  : 08-logs (Logs)
# Operation : read-only
# Help      : ./follow-logs.sh --help
#
# Generated from registry/08-logs.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='follow-logs'
TK_PURPOSE='Stream new log lines of a pod or of pods matching a selector until Ctrl+C or the time limit.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  follow-logs  (version 1.0.0, category 08-logs)

PURPOSE
  Stream new log lines of a pod or of pods matching a selector until Ctrl+C
  or the time limit.

SIMPLE EXPLANATION
  Logs are the notebook an employee keeps during the shift: every line says
  what happened and when. This script keeps showing new logs as they arrive,
  until you press Ctrl+C.

WHEN TO USE
  - You want to watch an application live.

USAGE
  Linux/macOS   ./follow-logs.sh [OPTIONS]
  Windows       follow-logs.bat [OPTIONS]
  PowerShell    .\follow-logs.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pod VALUE           Pod name
  --selector VALUE      Label selector, for example app=grocery-api
  --timeout VALUE       Stop following after this long [default: 1800]
  --tail VALUE          Lines of history to show first [default: 20]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --since VALUE         Only logs newer than this, for example 30m
  --since-time VALUE    Only logs after this RFC 3339 time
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
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./follow-logs.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    ./follow-logs.sh --namespace demo --selector app=grocery-api --search ERROR --timeout 10m
  Windows
    follow-logs.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q
    follow-logs.bat --namespace demo --selector app=grocery-api --search ERROR --timeout 10m

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl logs <pod> [--since --tail --previous --timestamps -c <container>]
  kubectl logs --selector=<labels> [--since --tail --previous --timestamps -c <container>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Stops by itself after --timeout (default 30 minutes) so a forgotten
  terminal does not stream forever. Press Ctrl+C to stop earlier.
  With a selector, at most --max-pods pods are followed and each line is
  prefixed with its pod.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods
  get pods/log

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-pod-logs, watch-pods, get-deployment-logs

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
tk_arg pod value '' 'k8sname' 0 'Pod name'
tk_arg selector value '' 'selector' 0 'Label selector, for example app=grocery-api'
tk_arg timeout value '1800' 'duration' 0 'Stop following after this long'
tk_arg tail value '20' 'int' 0 'Lines of history to show first'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg since value '' 'duration' 0 'Only logs newer than this, for example 30m'
tk_arg since-time value '' 'time' 0 'Only logs after this RFC 3339 time'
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
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_parse "$@"

main() {
  tk_conflict pod selector
  OPT_FOLLOW=true
  if [ -n "${OPT_POD}" ]; then
    tk_logs pod "${OPT_POD}"
  elif [ -n "${OPT_SELECTOR}" ]; then
    tk_logs selector "${OPT_SELECTOR}"
  else
    tk_fail 2 'Give --pod NAME or --selector LABELS to say whose logs to follow.'
  fi
}

tk_run main
