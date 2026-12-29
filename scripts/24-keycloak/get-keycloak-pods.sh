#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-keycloak-pods.sh - List the Keycloak pods with phase, readiness, restarts, node and age.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : ./get-keycloak-pods.sh --help
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-keycloak-pods'
TK_PURPOSE='List the Keycloak pods with phase, readiness, restarts, node and age.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-keycloak-pods  (version 1.0.0, category 24-keycloak)

PURPOSE
  List the Keycloak pods with phase, readiness, restarts, node and age.

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script reads
  the current Keycloak servers and shows them, so you can see what exists
  and how it is doing.

WHEN TO USE
  - You want to see the current Keycloak servers.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keycloak-pods.sh [OPTIONS]
  Windows       get-keycloak-pods.bat [OPTIONS]
  PowerShell    .\get-keycloak-pods.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --all-namespaces      Search every namespace
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./get-keycloak-pods.sh
    ./get-keycloak-pods.sh --output json
  Windows
    get-keycloak-pods.bat
    get-keycloak-pods.bat --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: POD, PHASE, READY, RESTARTS, NODE,
  IP, STARTED.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get pods --selector=app.kubernetes.io/name=keycloak -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods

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
  get-keycloak-status, get-keycloak-logs, describe-pod, get-keycloak-errors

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
  docs/19-Keycloak-Installation.md
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg all-namespaces flag '' '' 0 'Search every namespace'
tk_arg watch flag '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
tk_arg interval value '5' 'posint' 0 'Seconds between refreshes'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\t"}}{{.status.phase}}{{"\t"}}{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}{{"\t"}}{{range .status.containerStatuses}}{{if eq .name "keycloak"}}{{.restartCount}}{{end}}{{end}}{{"\t"}}{{.spec.nodeName}}{{"\t"}}{{.status.podIP}}{{"\t"}}{{.status.startTime}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_rows="${TPL_rows%$'\n'}"

main() {
  tk_list 'POD,PHASE,READY,RESTARTS,NODE,IP,STARTED' "${TPL_rows}" pods --selector=app.kubernetes.io/name=keycloak
}

tk_run main
