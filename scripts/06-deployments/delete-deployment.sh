#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# delete-deployment.sh - Delete a Deployment and its pods after confirmation.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : ./delete-deployment.sh --help
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='delete-deployment'
TK_PURPOSE='Delete a Deployment and its pods after confirmation.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  delete-deployment  (version 1.0.0, category 06-deployments)

PURPOSE
  Delete a Deployment and its pods after confirmation.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script removes deployments after asking for confirmation.

WHEN TO USE
  - The deployment is no longer needed.

USAGE
  Linux/macOS   ./delete-deployment.sh --name VALUE [OPTIONS]
  Windows       delete-deployment.bat --name VALUE [OPTIONS]
  PowerShell    .\delete-deployment.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name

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
    ./delete-deployment.sh --namespace demo --name grocery-api
    ./delete-deployment.sh --namespace demo --name grocery-api --dry-run
  Windows
    delete-deployment.bat --namespace demo --name grocery-api
    delete-deployment.bat --namespace demo --name grocery-api --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get deployment <name> -o name
  kubectl get deployment <name> -o go-template=<fields>
  kubectl delete deployment <name> (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  delete deployment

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
  backup-deployment, uninstall-helm-release, delete-service,
  delete-java-application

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
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Deployment name'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  if ! tk_ok kn get deployment "${OPT_NAME}" -o name; then
    tk_fail 6 "Deployment '${OPT_NAME}' was not found in namespace '$(tk_value 'NS')'."
  fi
  OPT_MANAGED="$(tk_get_try tpl '{{with .metadata.labels}}{{index . "app.kubernetes.io/managed-by"}}{{end}}' deployment "${OPT_NAME}")"
  if [ "${OPT_MANAGED}" = Helm ]; then
    tk_warn 'This Deployment belongs to a Helm release. Use uninstall-helm-release instead, or Helm will recreate or lose track of it.'
  fi
  tk_destroy "Delete deployment/${OPT_NAME} and its pods" delete deployment "${OPT_NAME}"
  tk_note 'Services, ConfigMaps, Secrets and PersistentVolumeClaims of the application are kept.'
}

tk_run main
