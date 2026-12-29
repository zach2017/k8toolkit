#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# export-events.sh - Save the events of a namespace (or of all namespaces) to a file for an incident record.
#
# Category  : 09-errors (Events and Error Analysis)
# Operation : local (no cluster change)
# Help      : ./export-events.sh --help
#
# Generated from registry/09-errors.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='export-events'
TK_PURPOSE='Save the events of a namespace (or of all namespaces) to a file for an incident record.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  export-events  (version 1.0.0, category 09-errors)

PURPOSE
  Save the events of a namespace (or of all namespaces) to a file for an
  incident record.

SIMPLE EXPLANATION
  Events are the announcements over the store loudspeaker: short notices
  about what just happened. This script saves a copy of the events to a
  file.

WHEN TO USE
  - You want to keep, compare or share the current state.

USAGE
  Linux/macOS   ./export-events.sh [OPTIONS]
  Windows       export-events.bat [OPTIONS]
  PowerShell    .\export-events.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --since VALUE         Only logs newer than this, for example 30m
  --warnings-only       Save only Warning events
  --file VALUE          File to write (default:
                        output/events-TIMESTAMP.FORMAT)
  --force               Overwrite an existing file
  --output VALUE        File format [default: json]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./export-events.sh --namespace demo
    ./export-events.sh --all-namespaces --warnings-only --since 2h --output csv
    ./export-events.sh --namespace demo --file ./output/incident-42-events.json --force
  Windows
    export-events.bat --namespace demo
    export-events.bat --all-namespaces --warnings-only --since 2h --output csv
    export-events.bat --namespace demo --file .\output/incident-42-events.json --force

EXPECTED OUTPUT
  The name of the file that was written. Nothing in the cluster is changed.

WHAT IT RUNS
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>
  kubectl get events --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Kubernetes deletes events after about one hour, so export them soon after
  an incident.
  An existing file is not overwritten unless --force is given.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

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
  export-logs, get-warning-events, generate-error-report,
  collect-support-bundle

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
  https://kubernetes.io/docs/tasks/debug/debug-application/
  https://kubernetes.io/docs/reference/kubectl/generated/kubectl_events/
============================================================
TK_HELP_EOF

tk_begin
tk_arg since value '' 'duration' 0 'Only logs newer than this, for example 30m'
tk_arg warnings-only flag '' '' 0 'Save only Warning events'
tk_arg file value '' 'path' 0 'File to write (default: output/events-TIMESTAMP.FORMAT)'
tk_arg force flag '' '' 0 'Overwrite an existing file'
tk_arg output value 'json' 'enum:json,csv,yaml,markdown,html,table' 0 'File format'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg all-namespaces flag '' '' 0 'Search every namespace'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{or .lastTimestamp .eventTime .metadata.creationTimestamp}}{{"\t"}}{{.metadata.namespace}}{{"\t"}}{{.type}}{{"\t"}}{{.reason}}{{"\t"}}{{.involvedObject.kind}}/{{.involvedObject.name}}{{"\t"}}{{or .count 1}}{{"\t"}}{{printf "%q" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rows="${TPL_rows%$'\n'}"

main() {
  [ -z "${OPT_FILE}" ] && OPT_FILE="$(tk_value 'OUT')/events-$(tk_value 'STAMP').${OPT_OUTPUT}"
  if [ -n "${OPT_WARNINGS_ONLY}" ]; then
    tk_export_table "${OPT_FILE}" 'LAST-SEEN,NAMESPACE,TYPE,REASON,OBJECT,COUNT,MESSAGE:unq' newer "${OPT_SINCE}" tpl "${TPL_rows}" events --field-selector=type=Warning --sort-by=.lastTimestamp
  else
    tk_export_table "${OPT_FILE}" 'LAST-SEEN,NAMESPACE,TYPE,REASON,OBJECT,COUNT,MESSAGE:unq' newer "${OPT_SINCE}" tpl "${TPL_rows}" events --sort-by=.lastTimestamp
  fi
}

tk_run main
