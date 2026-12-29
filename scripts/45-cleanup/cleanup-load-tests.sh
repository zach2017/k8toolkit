#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# cleanup-load-tests.sh - Delete every load test Job that start-load-test created in a namespace.
#
# Category  : 45-cleanup (Cleanup)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : ./cleanup-load-tests.sh --help
#
# Generated from registry/45-cleanup.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='cleanup-load-tests'
TK_PURPOSE='Delete every load test Job that start-load-test created in a namespace.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  cleanup-load-tests  (version 1.0.0, category 45-cleanup)

PURPOSE
  Delete every load test Job that start-load-test created in a namespace.

SIMPLE EXPLANATION
  A demonstration is like a guided tour of the store for new employees: the
  same steps, in order, with someone explaining. This script removes only
  what a demonstration created.

WHEN TO USE
  - You are finished with a demonstration.

USAGE
  Linux/macOS   ./cleanup-load-tests.sh [OPTIONS]
  Windows       cleanup-load-tests.bat [OPTIONS]
  PowerShell    .\cleanup-load-tests.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./cleanup-load-tests.sh --namespace demo --dry-run
    ./cleanup-load-tests.sh --namespace demo --yes
  Windows
    cleanup-load-tests.bat --namespace demo --dry-run
    cleanup-load-tests.bat --namespace demo --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get jobs --selector=tk.toolkit/load-test=true -o go-template=<fields>
  kubectl delete jobs --selector=tk.toolkit/load-test=true --cascade=foreground --wait=false (adds
  --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: not required.
  Only Jobs with the label tk.toolkit/load-test=true are deleted. They also
  remove themselves ten minutes after they finish.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list jobs
  delete jobs

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  stop-load-test, start-load-test, cleanup-demo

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
  docs/38-Cleanup-Guide.md
  https://helm.sh/docs/helm/helm_uninstall/
  https://kubernetes.io/docs/concepts/architecture/garbage-collection/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_names="${TPL_names%$'\n'}"

main() {
  OPT_JOBS="$(tk_get_try tpl "${TPL_names}" jobs --selector=tk.toolkit/load-test=true)"
  if [ -z "${OPT_JOBS}" ]; then
    tk_note "No load test Jobs in namespace $(tk_value 'NS'). Nothing to delete."
  else
    tk_destroy "Delete the load test Jobs in namespace $(tk_value 'NS')" delete jobs --selector=tk.toolkit/load-test=true --cascade=foreground --wait=false
  fi
}

tk_run main
