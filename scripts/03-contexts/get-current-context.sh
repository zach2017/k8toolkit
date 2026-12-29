#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-current-context.sh - Print the context that toolkit scripts will use right now.
#
# Category  : 03-contexts (Kubernetes Contexts)
# Operation : local (no cluster change)
# Help      : ./get-current-context.sh --help
#
# Generated from registry/03-contexts.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-current-context'
TK_PURPOSE='Print the context that toolkit scripts will use right now.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-current-context  (version 1.0.0, category 03-contexts)

PURPOSE
  Print the context that toolkit scripts will use right now.

SIMPLE EXPLANATION
  A context is like the key ring for one particular store: it says which
  store you are talking to and who you are there. This script reads the
  current contexts and shows them, so you can see what exists and how it is
  doing.

WHEN TO USE
  - You want to see the current contexts.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-current-context.sh [OPTIONS]
  Windows       get-current-context.bat [OPTIONS]
  PowerShell    .\get-current-context.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./get-current-context.sh
    ./get-current-context.sh --output json
  Windows
    get-current-context.bat
    get-current-context.bat --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl config view --minify -o go-template=<fields>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  With --context or a profile KUBE_CONTEXT the shown context is that one,
  not the kubeconfig's current-context.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  None in the cluster (reads the local kubeconfig).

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
  list-contexts, switch-context, describe-context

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
  https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/
  https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/
============================================================
TK_HELP_EOF

tk_begin
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_ctx <<'TK_BLOCK_EOF' || true
{{range .contexts}}{{.name}}{{"\t"}}{{.context.cluster}}{{"\t"}}{{.context.user}}{{"\t"}}{{or .context.namespace "default"}}{{end}}{{"\t"}}{{range .clusters}}{{.cluster.server}}{{end}}{{"\n"}}
TK_BLOCK_EOF
TPL_ctx="${TPL_ctx%$'\n'}"

main() {
  tk_table 'CONTEXT,CLUSTER,USER,NAMESPACE,SERVER' ktpl "${TPL_ctx}" config view --minify
}

tk_run main
