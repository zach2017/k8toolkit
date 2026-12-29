#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-deployment-logs.sh - Print the logs of every pod of a Deployment, each line prefixed with its pod.
#
# Category  : 08-logs (Logs)
# Operation : read-only
# Help      : ./get-deployment-logs.sh --help
#
# Generated from registry/08-logs.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-deployment-logs'
TK_PURPOSE='Print the logs of every pod of a Deployment, each line prefixed with its pod.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-deployment-logs  (version 1.0.0, category 08-logs)

PURPOSE
  Print the logs of every pod of a Deployment, each line prefixed with its
  pod.

SIMPLE EXPLANATION
  Logs are the notebook an employee keeps during the shift: every line says
  what happened and when. This script reads the current logs and shows them,
  so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current logs.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-deployment-logs.sh --name VALUE [OPTIONS]
  Windows       get-deployment-logs.bat --name VALUE [OPTIONS]
  PowerShell    .\get-deployment-logs.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name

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
    ./get-deployment-logs.sh --namespace demo --name grocery-api --since 15m
    ./get-deployment-logs.sh --namespace demo --name grocery-api --severity ERROR --max-pods 5
  Windows
    get-deployment-logs.bat --namespace demo --name grocery-api --since 15m
    get-deployment-logs.bat --namespace demo --name grocery-api --severity ERROR --max-pods 5

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get deployment <name> -o go-template=<fields>
  kubectl logs --selector=<labels> [--since --tail --previous --timestamps -c <container>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  --search, --exclude and --severity are applied on your computer after the
  lines are fetched. They are case-insensitive regular expressions.
  --severity ERROR keeps lines with an error marker (ERROR, FATAL,
  Exception, 'Caused by:' and Java stack frames). WARN adds warnings, INFO
  adds info lines.
  Masking is a safety net, not a guarantee: review logs before you share
  them.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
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
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-pod-logs, get-service-logs, get-application-errors, follow-logs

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
tk_arg name value '' 'k8sname' 1 'Deployment name'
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

IFS= read -r -d '' TPL_selector_of <<'TK_BLOCK_EOF' || true
{{$first := true}}{{range $k, $v := .spec.selector.matchLabels}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
TK_BLOCK_EOF
TPL_selector_of="${TPL_selector_of%$'\n'}"

main() {
  OPT_SEL="$(tk_get tpl "${TPL_selector_of}" deployment "${OPT_NAME}")" || exit $?
  tk_logs selector "${OPT_SEL}"
}

tk_run main
