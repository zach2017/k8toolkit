#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# export-configmap.sh - Save one ConfigMap as a clean YAML file that can be applied to another namespace or cluster.
#
# Category  : 13-configmaps (ConfigMaps)
# Operation : local (no cluster change)
# Help      : ./export-configmap.sh --help
#
# Generated from registry/13-configmaps.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='export-configmap'
TK_PURPOSE='Save one ConfigMap as a clean YAML file that can be applied to another namespace or cluster.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  export-configmap  (version 1.0.0, category 13-configmaps)

PURPOSE
  Save one ConfigMap as a clean YAML file that can be applied to another
  namespace or cluster.

SIMPLE EXPLANATION
  A ConfigMap is like the notice sheet taped next to a till: opening hours,
  prices of the day - settings anyone may read. This script saves a copy of
  the ConfigMaps to a file.

WHEN TO USE
  - You want to keep, compare or share the current state.

USAGE
  Linux/macOS   ./export-configmap.sh --configmap VALUE [OPTIONS]
  Windows       export-configmap.bat --configmap VALUE [OPTIONS]
  PowerShell    .\export-configmap.ps1 --configmap VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --configmap VALUE     ConfigMap name

OPTIONAL ARGUMENTS
  --file VALUE          File to write (default:
                        output/configmap-NAME-TIMESTAMP.yaml)
  --force               Overwrite an existing file
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./export-configmap.sh --namespace demo --configmap demo-config
    ./export-configmap.sh --namespace demo --configmap demo-config --file ./backups/demo-config.yaml --force
  Windows
    export-configmap.bat --namespace demo --configmap demo-config
    export-configmap.bat --namespace demo --configmap demo-config --file .\backups/demo-config.yaml --force

EXPECTED OUTPUT
  The name of the file that was written. Cluster-specific fields (uid,
  resourceVersion, managedFields) are left out.

WHAT IT RUNS
  kubectl get configmap <configmap> -o go-template=<fields>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The namespace is written into the file. Edit it, or apply with another
  --namespace, to copy the ConfigMap elsewhere.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list configmap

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

RELATED SCRIPTS
  get-configmaps, backup-configmaps, apply-deployment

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
tk_arg file value '' 'path' 0 'File to write (default: output/configmap-NAME-TIMESTAMP.yaml)'
tk_arg force flag '' '' 0 'Overwrite an existing file'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_cm_export <<'TK_BLOCK_EOF' || true
{{"apiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: "}}{{.metadata.name}}{{"\n  namespace: "}}{{.metadata.namespace}}{{"\n"}}{{with .metadata.labels}}{{"  labels:\n"}}{{range $k, $v := .}}{{"    "}}{{printf "%q" $k}}: {{printf "%q" $v}}{{"\n"}}{{end}}{{end}}{{with .data}}{{"data:\n"}}{{range $k, $v := .}}{{"  "}}{{printf "%q" $k}}: {{printf "%q" $v}}{{"\n"}}{{end}}{{end}}{{with .binaryData}}{{"binaryData:\n"}}{{range $k, $v := .}}{{"  "}}{{printf "%q" $k}}: {{printf "%q" $v}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_cm_export="${TPL_cm_export%$'\n'}"

main() {
  [ -z "${OPT_FILE}" ] && OPT_FILE="$(tk_value 'OUT')/configmap-${OPT_CONFIGMAP}-$(tk_value 'STAMP').yaml"
  tk_save_to "${OPT_FILE}" tpl "${TPL_cm_export}" configmap "${OPT_CONFIGMAP}"
}

tk_run main
