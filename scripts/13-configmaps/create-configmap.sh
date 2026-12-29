#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-configmap.sh - Create or update a ConfigMap from KEY=VALUE pairs given on the command line.
#
# Category  : 13-configmaps (ConfigMaps)
# Operation : CHANGE (modifies resources)
# Help      : ./create-configmap.sh --help
#
# Generated from registry/13-configmaps.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-configmap'
TK_PURPOSE='Create or update a ConfigMap from KEY=VALUE pairs given on the command line.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-configmap  (version 1.0.0, category 13-configmaps)

PURPOSE
  Create or update a ConfigMap from KEY=VALUE pairs given on the command
  line.

SIMPLE EXPLANATION
  A ConfigMap is the notice board in the staff room: opening hours, today's
  specials, which supplier to call. Everyone may read it. Things that must
  stay private, like the safe combination, do not belong on the notice board
  - they belong in a Secret.

WHEN TO USE
  - You need a new ConfigMap.

USAGE
  Linux/macOS   ./create-configmap.sh --name VALUE --data VALUE [OPTIONS]
  Windows       create-configmap.bat --name VALUE --data VALUE [OPTIONS]
  PowerShell    .\create-configmap.ps1 --name VALUE --data VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          ConfigMap name
  --data VALUE          Setting to store, as KEY=VALUE (repeatable)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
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
    ./create-configmap.sh --namespace demo --name demo-config --data greeting=hello --data environment=demo
    ./create-configmap.sh --namespace demo --name demo-config --data greeting=hello --dry-run
  Windows
    create-configmap.bat --namespace demo --name demo-config --data greeting=hello --data environment=demo
    create-configmap.bat --namespace demo --name demo-config --data greeting=hello --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create configmap <name> [--from-literal=<_>] --dry-run=client -o yaml | kubectl apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Running it again replaces the listed keys (kubectl apply).
  Never put passwords, tokens or keys in a ConfigMap. Use
  create-secret-from-file or create-secret-from-env.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch configmap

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-configmap-from-file, update-configmap, get-configmaps,
  create-secret-from-env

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
tk_arg name value '' 'k8sname' 1 'ConfigMap name'
tk_arg data multi '' 'kv' 1 'Setting to store, as KEY=VALUE (repeatable)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a _i _k _v
  a=("Create or update configmap/${OPT_NAME}" configmap "${OPT_NAME}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--from-literal=${_i}"); done < <(tk_items "${OPT_DATA}")
  tk_ensure "${a[@]}"
  tk_note 'Pods read ConfigMap values at start-up. Restart the workload (restart-deployment) to pick up changes to environment variables.'
}

tk_run main
