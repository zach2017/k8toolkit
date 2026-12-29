#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# delete-configmap.sh - Delete a ConfigMap after confirmation, warning when pods still use it.
#
# Category  : 13-configmaps (ConfigMaps)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : ./delete-configmap.sh --help
#
# Generated from registry/13-configmaps.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='delete-configmap'
TK_PURPOSE='Delete a ConfigMap after confirmation, warning when pods still use it.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  delete-configmap  (version 1.0.0, category 13-configmaps)

PURPOSE
  Delete a ConfigMap after confirmation, warning when pods still use it.

SIMPLE EXPLANATION
  A ConfigMap is like the notice sheet taped next to a till: opening hours,
  prices of the day - settings anyone may read. This script removes
  ConfigMaps after asking for confirmation.

WHEN TO USE
  - The ConfigMap is no longer needed.

USAGE
  Linux/macOS   ./delete-configmap.sh --configmap VALUE [OPTIONS]
  Windows       delete-configmap.bat --configmap VALUE [OPTIONS]
  PowerShell    .\delete-configmap.ps1 --configmap VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --configmap VALUE     ConfigMap name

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
    ./delete-configmap.sh --namespace demo --configmap demo-config --dry-run
    ./delete-configmap.sh --namespace demo --configmap demo-config --yes
  Windows
    delete-configmap.bat --namespace demo --configmap demo-config --dry-run
    delete-configmap.bat --namespace demo --configmap demo-config --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get configmap <configmap> -o name
  kubectl get pods -o go-template=<fields>
  kubectl delete configmap <configmap> (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list configmap
  delete configmap

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-configmaps, export-configmap, delete-secret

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
  https://kubernetes.io/docs/concepts/configuration/configmap/
  https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/
============================================================
TK_HELP_EOF

tk_begin
tk_arg configmap value '' 'k8sname' 1 'ConfigMap name'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  if ! tk_ok kn get configmap "${OPT_CONFIGMAP}" -o name; then
    tk_fail 6 "ConfigMap '${OPT_CONFIGMAP}' was not found in namespace '$(tk_value 'NS')'."
  fi
  OPT_USERS="$(tk_get_try grep . tpl "{{range .items}}{{\$n := .metadata.name}}{{\$hit := false}}{{range .spec.volumes}}{{with .configMap}}{{if eq .name \"${OPT_CONFIGMAP}\"}}{{\$hit = true}}{{end}}{{end}}{{end}}{{range .spec.containers}}{{range .envFrom}}{{with .configMapRef}}{{if eq .name \"${OPT_CONFIGMAP}\"}}{{\$hit = true}}{{end}}{{end}}{{end}}{{range .env}}{{with .valueFrom}}{{with .configMapKeyRef}}{{if eq .name \"${OPT_CONFIGMAP}\"}}{{\$hit = true}}{{end}}{{end}}{{end}}{{end}}{{end}}{{if \$hit}}{{\$n}} {{end}}{{end}}" pods)"
  if [ -n "${OPT_USERS}" ]; then
    tk_warn "These pods use the ConfigMap: ${OPT_USERS}. They keep running, but new or restarted pods will fail with CreateContainerConfigError or FailedMount."
  fi
  tk_destroy "Delete configmap/${OPT_CONFIGMAP}" delete configmap "${OPT_CONFIGMAP}"
}

tk_run main
