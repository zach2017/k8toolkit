#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# summarize-errors.sh - Count the well-known problems found in events and container states, or list every problem the toolkit can recognise.
#
# Category  : 09-errors (Events and Error Analysis)
# Operation : read-only
# Help      : ./summarize-errors.sh --help
#
# Generated from registry/09-errors.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='summarize-errors'
TK_PURPOSE='Count the well-known problems found in events and container states, or list every problem the toolkit can recognise.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  summarize-errors  (version 1.0.0, category 09-errors)

PURPOSE
  Count the well-known problems found in events and container states, or
  list every problem the toolkit can recognise.

SIMPLE EXPLANATION
  Many different-looking error messages come from a small number of
  well-known problems. This script reads the warning events and container
  states and counts how often each known problem shows up - like a store
  manager tallying complaints by type instead of reading every note one by
  one.

WHEN TO USE
  - There is too much output to read by hand.

USAGE
  Linux/macOS   ./summarize-errors.sh [OPTIONS]
  Windows       summarize-errors.bat [OPTIONS]
  PowerShell    .\summarize-errors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --list                List every problem in the catalog instead of
                        scanning the cluster
  --problem VALUE       Print the full explanation of one catalog entry, for
                        example crashloopbackoff
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, json, csv, yaml, markdown,
                        html, text (default: profile value, else table)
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
    ./summarize-errors.sh --namespace demo
    ./summarize-errors.sh --all-namespaces --output json
    ./summarize-errors.sh --list
    ./summarize-errors.sh --problem crashloopbackoff
  Windows
    summarize-errors.bat --namespace demo
    summarize-errors.bat --all-namespaces --output json
    summarize-errors.bat --list
    summarize-errors.bat --problem crashloopbackoff

EXPECTED OUTPUT
  A table with one row per recognised problem: how many lines matched, the
  catalog ID and one example line.
  An empty table means no known problem pattern was found - it does not
  prove the namespace is healthy.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The catalog is in lib/common/error-catalog.tsv. --list and --problem work
  without a cluster.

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
  generate-error-report, get-recent-errors, get-warning-events,
  get-application-errors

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
tk_arg list flag '' '' 0 'List every problem in the catalog instead of scanning the cluster'
tk_arg problem value '' 'name' 0 'Print the full explanation of one catalog entry, for example crashloopbackoff'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg all-namespaces flag '' '' 0 'Search every namespace'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_problem_text <<'TK_BLOCK_EOF' || true
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.300s" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_problem_text="${TPL_problem_text%$'\n'}"

IFS= read -r -d '' TPL_state_lines <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{range .status.initContainerStatuses}}{{with .state.waiting}}{{$p.metadata.name}} (init) {{.reason}}: {{printf "%.160s" (or .message "")}}{{"\n"}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{$p.metadata.name}}/{{$c}} {{.reason}}: {{printf "%.160s" (or .message "")}}{{"\n"}}{{end}}{{with .state.terminated}}{{if ne .reason "Completed"}}{{$p.metadata.name}}/{{$c}} {{.reason}} exit code {{.exitCode}}{{"\n"}}{{end}}{{end}}{{with .lastState.terminated}}{{if ne .reason "Completed"}}{{$p.metadata.name}}/{{$c}} last terminated: {{.reason}} exit code {{.exitCode}}{{"\n"}}{{end}}{{end}}{{end}}{{if eq (or .status.reason "") "Evicted"}}{{$p.metadata.name}} Evicted: {{printf "%.160s" (or .status.message "")}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_state_lines="${TPL_state_lines%$'\n'}"

main() {
  if [ -n "${OPT_PROBLEM}" ]; then
    tk_explain_error "${OPT_PROBLEM}"
  elif [ -n "${OPT_LIST}" ]; then
    tk_table 'ID,PROBLEM,RELATED-SCRIPTS' fn tk_catalog_list
  else
    tk_table 'PROBLEM,OCCURRENCES,ID,EXAMPLE' catalog-count join tpl "${TPL_problem_text}" events --field-selector=type=Warning -- tpl "${TPL_state_lines}" pods
    tk_note 'Run generate-error-report for the explanation of each problem, or summarize-errors --problem ID for one.'
  fi
}

tk_run main
